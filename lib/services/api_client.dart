import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/api_models.dart';

/// Erreur métier remontée par l'API (message lisible par l'utilisateur).
class ApiException implements Exception {
  ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Client HTTP de l'API Smart Greenhouse.
///
/// L'URL de base peut être surchargée au build :
///   flutter build web --dart-define=API_BASE_URL=https://exemple/api
class ApiClient {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://smartgreenhouse-v98g.onrender.com',
  );

  /// Le plan gratuit Render met quelques dizaines de secondes à réveiller
  /// le service : on laisse une marge confortable.
  static const Duration defaultTimeout = Duration(seconds: 75);

  /// Jeton JWT de la session courante (mémoire uniquement).
  static String? authToken;

  /// Utilisateur associé à la session courante.
  static ApiUser? currentUser;

  static bool get isAuthenticated => authToken != null;

  static Uri _uri(String path) => Uri.parse('$baseUrl$path');

  static Map<String, String> _headers({
    bool auth = true,
    String? contentType,
  }) {
    final headers = <String, String>{'Accept': 'application/json'};
    if (contentType != null) headers['Content-Type'] = contentType;
    if (auth && authToken != null) {
      headers['Authorization'] = 'Bearer $authToken';
    }
    return headers;
  }

  static Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
    String? contentType,
    Duration timeout = defaultTimeout,
  }) async {
    final uri = _uri(path);
    final headers = _headers(auth: auth, contentType: contentType);

    http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers).timeout(timeout);
          break;
        case 'POST':
          response = await http
              .post(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(timeout);
          break;
        case 'PATCH':
          response = await http
              .patch(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(timeout);
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: headers).timeout(timeout);
          break;
        default:
          throw ApiException('Méthode HTTP non supportée : $method');
      }
    } on TimeoutException {
      throw ApiException(
        'Le serveur met trop de temps à répondre. '
        "L'API est peut-être en veille : réessayez dans une minute.",
      );
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException('Impossible de joindre le serveur : $error');
    }

    dynamic payload;
    if (response.body.isNotEmpty) {
      try {
        payload = jsonDecode(response.body);
      } on FormatException {
        // Réponse non JSON : on garde le message générique ci-dessous.
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return payload;
    }

    if (auth && response.statusCode == 401) {
      authToken = null;
      currentUser = null;
    }

    throw ApiException(
      _extractError(payload, response.statusCode),
    );
  }

  static String _extractError(dynamic payload, int statusCode) {
    if (payload is Map) {
      final violations = payload['violations'];
      if (violations is List && violations.isNotEmpty) {
        final messages = violations
            .map((violation) {
              if (violation is Map) {
                final property = violation['propertyPath'];
                final message = violation['message'];
                if (message is String && message.isNotEmpty) {
                  return property is String && property.isNotEmpty
                      ? '$property : $message'
                      : message;
                }
              }
              return null;
            })
            .whereType<String>()
            .toList();
        if (messages.isNotEmpty) return messages.join('\n');
      }

      final error = payload['error'];
      if (error is String && error.isNotEmpty) {
        final details = payload['details'];
        if (details is Map && details.isNotEmpty) {
          final formatted = details.entries
              .map((entry) => '${entry.key}: ${entry.value}')
              .join(', ');
          return '$error ($formatted)';
        }
        return error;
      }

      for (final key in const ['detail', 'message', 'title']) {
        final value = payload[key];
        if (value is String && value.isNotEmpty) return value;
      }
    }

    switch (statusCode) {
      case 400:
        return 'Requête invalide.';
      case 401:
        return 'Session expirée ou identifiants invalides.';
      case 403:
        return 'Action non autorisée.';
      case 404:
        return 'Ressource introuvable.';
      case 409:
        return 'Cette ressource existe déjà.';
      case 422:
        return 'Les données envoyées sont invalides.';
      default:
        return 'Erreur du serveur (HTTP $statusCode).';
    }
  }

  static Map<String, dynamic> _asMap(dynamic payload) {
    if (payload is Map<String, dynamic>) return payload;
    if (payload is Map) {
      return payload.map((key, value) => MapEntry(key.toString(), value));
    }
    throw ApiException('Réponse du serveur invalide.');
  }

  static List<Map<String, dynamic>> _asCollection(dynamic payload) {
    dynamic raw = payload;
    if (payload is Map) {
      raw = payload['hydra:member'] ??
          payload['member'] ??
          payload['items'] ??
          payload['data'];
    }
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map(
            (item) => item.map(
              (key, value) => MapEntry(key.toString(), value),
            ),
          )
          .toList();
    }
    return const [];
  }

  static String _withPage(String path, int page) {
    final separator = path.contains('?') ? '&' : '?';
    return '$path${separator}page=$page';
  }

  /// Récupère une collection paginée. L'API renvoie un tableau JSON brut
  /// avec `Accept: application/json` ; on accepte aussi les enveloppes
  /// `member` / `hydra:member` pour rester compatible.
  static Future<List<Map<String, dynamic>>> getCollection(
    String path, {
    int maxPages = 5,
  }) async {
    final items = <Map<String, dynamic>>[];
    final seen = <String>{};

    for (var page = 1; page <= maxPages; page++) {
      final payload = await _request('GET', _withPage(path, page));
      final pageItems = _asCollection(payload);
      if (pageItems.isEmpty) break;

      var added = 0;
      for (final item in pageItems) {
        final key = item['id']?.toString() ?? jsonEncode(item);
        if (seen.add(key)) {
          items.add(item);
          added++;
        }
      }

      // Si l'API ne pagine pas réellement, on évite une boucle infinie.
      if (added == 0) break;
    }

    return items;
  }

  // ---------------------------------------------------------------------------
  // Authentification et profil
  // ---------------------------------------------------------------------------

  static Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    await _request(
      'POST',
      '/api/register',
      auth: false,
      contentType: 'application/json',
      body: {
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'password': password,
      },
    );
  }

  static Future<ApiUser> login({
    required String email,
    required String password,
  }) async {
    final payload = await _request(
      'POST',
      '/auth/login',
      auth: false,
      contentType: 'application/json',
      body: {'email': email, 'password': password},
    );

    final map = _asMap(payload);
    final token = map['token'];
    if (token is! String || token.isEmpty) {
      throw ApiException('Réponse de connexion invalide.');
    }

    authToken = token;
    final user = ApiUser.fromJson(map);
    currentUser = user;
    return user;
  }

  static Future<ApiUser> fetchMe() async {
    final payload = await _request('GET', '/api/me');
    final user = ApiUser.fromJson(_asMap(payload));
    currentUser = user;
    return user;
  }

  static void logout() {
    authToken = null;
    currentUser = null;
  }

  // ---------------------------------------------------------------------------
  // Serres / appareils
  // ---------------------------------------------------------------------------

  static Future<List<ApiDevice>> fetchDevices({int maxPages = 3}) async {
    final items = await getCollection('/api/devices', maxPages: maxPages);
    return items.map(ApiDevice.fromJson).toList();
  }

  static Future<ApiDevice> fetchDevice(int id) async {
    final payload = await _request('GET', '/api/devices/$id');
    return ApiDevice.fromJson(_asMap(payload));
  }

  static Future<ApiDevice> createDevice({
    required String no,
    String? location,
  }) async {
    final payload = await _request(
      'POST',
      '/api/devices',
      contentType: 'application/json',
      body: {
        'no': no.trim(),
        if (location != null && location.trim().isNotEmpty)
          'location': location.trim(),
      },
    );
    return ApiDevice.fromJson(_asMap(payload));
  }

  static Future<ApiDevice> updateDevice(
    int id, {
    String? no,
    String? location,
    bool? isActive,
  }) async {
    final payload = await _request(
      'PATCH',
      '/api/devices/$id',
      contentType: 'application/merge-patch+json',
      body: {
        if (no != null) 'no': no.trim(),
        if (location != null) 'location': location.trim(),
        'isActive': ?isActive,
      },
    );
    return ApiDevice.fromJson(_asMap(payload));
  }

  static Future<void> deleteDevice(int id) async {
    await _request('DELETE', '/api/devices/$id');
  }

  static Future<String> regenerateDeviceToken(int id) async {
    final payload = await _request(
      'POST',
      '/api/devices/$id/regenerate-token',
      contentType: 'application/json',
      body: const {},
    );
    final map = _asMap(payload);
    final token = map['plainApiToken'];
    if (token is! String || token.isEmpty) {
      throw ApiException('Le serveur n’a pas renvoyé de jeton.');
    }
    return token;
  }

  // ---------------------------------------------------------------------------
  // Capteurs
  // ---------------------------------------------------------------------------

  static Future<List<ApiSensor>> fetchSensors({int maxPages = 5}) async {
    final items = await getCollection('/api/sensors', maxPages: maxPages);
    return items.map(ApiSensor.fromJson).toList();
  }

  static Future<List<ApiSensor>> fetchSensorsForDevice(
    int deviceId, {
    int maxPages = 5,
  }) async {
    final sensors = await fetchSensors(maxPages: maxPages);
    return sensors.where((sensor) => sensor.deviceId == deviceId).toList();
  }

  static Future<ApiSensor> fetchSensor(int id) async {
    final payload = await _request('GET', '/api/sensors/$id');
    return ApiSensor.fromJson(_asMap(payload));
  }

  static Future<ApiSensor> createSensor({
    required int deviceId,
    required String type,
    required String unit,
    String? label,
  }) async {
    final payload = await _request(
      'POST',
      '/api/sensors',
      contentType: 'application/json',
      body: {
        'device': '/api/devices/$deviceId',
        'type': type.trim(),
        'unit': unit.trim(),
        if (label != null && label.trim().isNotEmpty) 'label': label.trim(),
      },
    );
    return ApiSensor.fromJson(_asMap(payload));
  }

  static Future<void> deleteSensor(int id) async {
    await _request('DELETE', '/api/sensors/$id');
  }

  // ---------------------------------------------------------------------------
  // Mesures
  // ---------------------------------------------------------------------------

  static Future<List<ApiMeasurement>> fetchMeasurements({
    int maxPages = 10,
  }) async {
    final items = await getCollection('/api/measurements', maxPages: maxPages);
    final measurements = items.map(ApiMeasurement.fromJson).toList();
    measurements.sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    return measurements;
  }

  static Future<List<ApiMeasurement>> fetchMeasurementsForSensor(
    int sensorId, {
    int maxPages = 10,
  }) async {
    final measurements = await fetchMeasurements(maxPages: maxPages);
    return measurements
        .where((measurement) => measurement.sensorId == sensorId)
        .toList();
  }

  static Future<ApiMeasurement> createMeasurement({
    required int sensorId,
    required double value,
    DateTime? measuredAt,
  }) async {
    final payload = await _request(
      'POST',
      '/api/measurements',
      contentType: 'application/json',
      body: {
        'sensor': '/api/sensors/$sensorId',
        'value': value,
        'measuredAt': (measuredAt ?? DateTime.now()).toUtc().toIso8601String(),
      },
    );
    return ApiMeasurement.fromJson(_asMap(payload));
  }

  // ---------------------------------------------------------------------------
  // Commandes
  // ---------------------------------------------------------------------------

  static Future<List<ApiCommand>> fetchCommands({int maxPages = 3}) async {
    final items = await getCollection('/api/commands', maxPages: maxPages);
    final commands = items.map(ApiCommand.fromJson).toList();
    commands.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return commands;
  }

  static Future<ApiCommand> createCommand({
    required int deviceId,
    required String actuator,
    required String action,
    int? durationSeconds,
  }) async {
    final payload = await _request(
      'POST',
      '/api/commands',
      contentType: 'application/json',
      body: {
        'device': '/api/devices/$deviceId',
        'actuator': actuator.trim(),
        'action': action.trim().toUpperCase(),
        if (durationSeconds != null && durationSeconds > 0)
          'durationSeconds': durationSeconds,
      },
    );
    return ApiCommand.fromJson(_asMap(payload));
  }
}
