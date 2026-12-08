import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Erreur métier remontée par l'API (message lisible par l'utilisateur).
class ApiException implements Exception {
  ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Petit client HTTP pour l'API Smart Greenhouse.
///
/// L'URL de base peut être surchargée au build :
///   flutter build web --dart-define=API_BASE_URL=https://exemple/api
class ApiClient {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://smartgreenhouse-v98g.onrender.com',
  );

  /// Jeton JWT de la session courante (mémoire uniquement).
  static String? authToken;

  static Uri _uri(String path) => Uri.parse('$baseUrl$path');

  static Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    Duration timeout = const Duration(seconds: 75),
  }) async {
    http.Response response;

    try {
      response = await http
          .post(
            _uri(path),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw ApiException(
        "Le serveur met trop de temps à répondre. "
        "L'API est peut-être en veille : réessayez dans une minute.",
      );
    } catch (error) {
      throw ApiException('Impossible de joindre le serveur : $error');
    }

    Map<String, dynamic> payload = const {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          payload = decoded;
        }
      } on FormatException {
        // Réponse non JSON : on garde le message générique ci-dessous.
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return payload;
    }

    throw ApiException(
      _extractError(payload) ??
          'Erreur du serveur (HTTP ${response.statusCode}).',
    );
  }

  static String? _extractError(Map<String, dynamic> payload) {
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

    for (final key in const ['message', 'detail']) {
      final value = payload[key];
      if (value is String && value.isNotEmpty) {
        return value;
      }
    }

    return null;
  }

  static Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    await postJson('/api/register', {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'password': password,
    });
  }

  static Future<String> login({
    required String email,
    required String password,
  }) async {
    final payload = await postJson('/auth/login', {
      'email': email,
      'password': password,
    });

    final token = payload['token'];
    if (token is! String || token.isEmpty) {
      throw ApiException('Réponse de connexion invalide.');
    }

    authToken = token;
    return token;
  }
}
