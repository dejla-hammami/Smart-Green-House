/// Modèles de données renvoyés par l'API Smart Greenhouse.
library;

int _asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _asDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

String _asString(dynamic value, [String fallback = '']) {
  if (value is String) return value;
  if (value == null) return fallback;
  return value.toString();
}

String? _asNullableString(dynamic value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

DateTime? _asDate(dynamic value) {
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}

int? _relationId(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final match = RegExp(r'(\d+)$').firstMatch(value);
    if (match != null) return int.tryParse(match.group(1)!);
  }
  if (value is Map<String, dynamic>) {
    return _relationId(value['id']);
  }
  return null;
}

List<int> _relationIds(dynamic value) {
  if (value is List) {
    return value.map(_relationId).whereType<int>().toList();
  }
  return const [];
}

/// Utilisateur connecté.
class ApiUser {
  const ApiUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.roles,
  });

  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final List<String> roles;

  factory ApiUser.fromJson(Map<String, dynamic> json) {
    return ApiUser(
      id: _asInt(json['id']),
      firstName: _asString(json['firstName']),
      lastName: _asString(json['lastName']),
      email: _asString(json['email']),
      roles: (json['roles'] as List?)?.whereType<String>().toList() ?? const [],
    );
  }

  String get fullName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? email : name;
  }

  String get initials {
    final first = firstName.trim();
    final last = lastName.trim();
    if (first.isNotEmpty && last.isNotEmpty) {
      return '${first[0]}${last[0]}'.toUpperCase();
    }
    final source = first.isNotEmpty ? first : (last.isNotEmpty ? last : email);
    return source.isEmpty ? '?' : source[0].toUpperCase();
  }

  bool get isAdmin => roles.contains('ROLE_ADMIN');
}

/// Serre / appareil connecté.
class ApiDevice {
  const ApiDevice({
    required this.id,
    required this.no,
    required this.location,
    required this.isActive,
    required this.lastSeenAt,
    required this.createdAt,
    required this.sensorIds,
    required this.commandIds,
    this.plainApiToken,
  });

  final int id;
  final String no;
  final String? location;
  final bool isActive;
  final DateTime? lastSeenAt;
  final DateTime createdAt;
  final List<int> sensorIds;
  final List<int> commandIds;

  /// Jeton en clair, présent uniquement dans la réponse de création
  /// ou de régénération. Il n'est jamais relu ensuite depuis l'API.
  final String? plainApiToken;

  factory ApiDevice.fromJson(Map<String, dynamic> json) {
    return ApiDevice(
      id: _asInt(json['id']),
      no: _asString(json['no'], 'Serre sans nom'),
      location: _asNullableString(json['location']),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      lastSeenAt: _asDate(json['lastSeenAt']),
      createdAt: _asDate(json['createdAt']) ?? DateTime.now(),
      sensorIds: _relationIds(json['sensors']),
      commandIds: _relationIds(json['commands']),
      plainApiToken: _asNullableString(json['plainApiToken']),
    );
  }

  bool get isOnline {
    if (!isActive) return false;
    final seen = lastSeenAt;
    if (seen == null) return true;
    return DateTime.now().difference(seen).inMinutes < 15;
  }

  String get displayLocation {
    final value = location?.trim();
    return (value == null || value.isEmpty) ? 'Emplacement non renseigné' : value;
  }
}

/// Capteur rattaché à une serre.
class ApiSensor {
  const ApiSensor({
    required this.id,
    required this.deviceId,
    required this.type,
    required this.unit,
    required this.label,
    required this.measurementIds,
  });

  final int id;
  final int deviceId;
  final String type;
  final String unit;
  final String? label;
  final List<int> measurementIds;

  factory ApiSensor.fromJson(Map<String, dynamic> json) {
    return ApiSensor(
      id: _asInt(json['id']),
      deviceId: _relationId(json['device']) ?? 0,
      type: _asString(json['type'], 'sensor'),
      unit: _asString(json['unit']),
      label: _asNullableString(json['label']),
      measurementIds: _relationIds(json['measurements']),
    );
  }

  String get title {
    final custom = label?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return prettySensorType(type);
  }
}

/// Mesure ponctuelle enregistrée par un capteur.
class ApiMeasurement {
  const ApiMeasurement({
    required this.id,
    required this.sensorId,
    required this.value,
    required this.measuredAt,
    required this.createdAt,
  });

  final int id;
  final int sensorId;
  final double value;
  final DateTime measuredAt;
  final DateTime createdAt;

  factory ApiMeasurement.fromJson(Map<String, dynamic> json) {
    final measured = _asDate(json['measuredAt']) ?? DateTime.now();
    return ApiMeasurement(
      id: _asInt(json['id']),
      sensorId: _relationId(json['sensor']) ?? 0,
      value: _asDouble(json['value']),
      measuredAt: measured,
      createdAt: _asDate(json['createdAt']) ?? measured,
    );
  }
}

/// Commande envoyée à un actionneur d'une serre.
class ApiCommand {
  const ApiCommand({
    required this.id,
    required this.deviceId,
    required this.actuator,
    required this.action,
    required this.durationSeconds,
    required this.status,
    required this.createdAt,
    required this.executedAt,
  });

  final int id;
  final int deviceId;
  final String actuator;
  final String action;
  final int? durationSeconds;
  final String status;
  final DateTime createdAt;
  final DateTime? executedAt;

  factory ApiCommand.fromJson(Map<String, dynamic> json) {
    return ApiCommand(
      id: _asInt(json['id']),
      deviceId: _relationId(json['device']) ?? 0,
      actuator: _asString(json['actuator'], 'actuator'),
      action: _asString(json['action'], 'ON'),
      durationSeconds: json['durationSeconds'] is num
          ? (json['durationSeconds'] as num).toInt()
          : null,
      status: _asString(json['status'], 'pending'),
      createdAt: _asDate(json['createdAt']) ?? DateTime.now(),
      executedAt: _asDate(json['executedAt']),
    );
  }

  bool get isPending => status.toLowerCase() == 'pending';
}

/// Transforme un type technique (`soil_moisture`, `soilMoisture`, ...)
/// en libellé lisible.
String prettySensorType(String type) {
  final normalized =
      type.trim().toLowerCase().replaceAll(RegExp(r'[\s_\-]+'), '');

  switch (normalized) {
    case 'temperature':
    case 'airtemperature':
      return 'Température';
    case 'soiltemperature':
      return 'Température du sol';
    case 'humidity':
    case 'airhumidity':
      return 'Humidité de l’air';
    case 'soilhumidity':
    case 'soilmoisture':
      return 'Humidité du sol';
    case 'light':
    case 'lightintensity':
    case 'luminosity':
      return 'Intensité lumineuse';
    case 'waterlevel':
      return 'Niveau d’eau';
    case 'co2':
    case 'carbondioxide':
      return 'CO₂';
    case 'ph':
      return 'pH du sol';
    default:
      break;
  }

  final spaced = type
      .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'),
        (match) => '${match[1]} ${match[2]}',
      )
      .replaceAll(RegExp(r'[\s_\-]+'), ' ')
      .trim();

  if (spaced.isEmpty) return 'Capteur';

  return spaced
      .split(' ')
      .where((word) => word.isNotEmpty)
      .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase())
      .join(' ');
}
