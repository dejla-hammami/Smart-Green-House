import 'package:material_ui/material_ui.dart';

/// Apparence et plage de normale associées à un type de capteur.
class SensorStyle {
  const SensorStyle({
    required this.icon,
    required this.color,
    required this.background,
    required this.description,
    this.min,
    this.max,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String description;
  final double? min;
  final double? max;
}

String normalizeSensorType(String type) =>
    type.trim().toLowerCase().replaceAll(RegExp(r'[\s_\-]+'), '');

SensorStyle sensorStyle(String type) {
  switch (normalizeSensorType(type)) {
    case 'temperature':
    case 'airtemperature':
      return const SensorStyle(
        icon: Icons.thermostat_rounded,
        color: Color(0xFFE87545),
        background: Color(0xFFFFF1EB),
        description:
            'Mesure la température de l’air à l’intérieur de la serre.',
        min: 10,
        max: 32,
      );
    case 'soiltemperature':
      return const SensorStyle(
        icon: Icons.device_thermostat_rounded,
        color: Color(0xFFE67E22),
        background: Color(0xFFFFF1EB),
        description:
            'Mesure la température du sol autour des racines des plantes.',
        min: 10,
        max: 30,
      );
    case 'humidity':
    case 'airhumidity':
      return const SensorStyle(
        icon: Icons.water_drop_outlined,
        color: Color(0xFF3686C8),
        background: Color(0xFFEAF4FC),
        description:
            'Mesure la quantité de vapeur d’eau présente dans l’air de la serre.',
        min: 35,
        max: 85,
      );
    case 'soilhumidity':
    case 'soilmoisture':
      return const SensorStyle(
        icon: Icons.grass_rounded,
        color: Color(0xFF659B48),
        background: Color(0xFFEDF5E8),
        description: 'Mesure la quantité d’eau présente dans le sol.',
        min: 20,
        max: 80,
      );
    case 'light':
    case 'lightintensity':
    case 'luminosity':
      return const SensorStyle(
        icon: Icons.light_mode_outlined,
        color: Color(0xFFC18A28),
        background: Color(0xFFFFF7E6),
        description:
            'Mesure l’intensité lumineuse reçue par les plantes.',
        min: 150,
        max: 1500,
      );
    case 'waterlevel':
      return const SensorStyle(
        icon: Icons.water_rounded,
        color: Color(0xFF2196F3),
        background: Color(0xFFEAF4FC),
        description:
            'Indique le niveau d’eau disponible dans le réservoir d’irrigation.',
        min: 20,
        max: 100,
      );
    case 'co2':
    case 'carbondioxide':
      return const SensorStyle(
        icon: Icons.air_rounded,
        color: Color(0xFF4C86B8),
        background: Color(0xFFEAF4FC),
        description:
            'Mesure la concentration de dioxyde de carbone dans la serre.',
        min: 300,
        max: 1500,
      );
    case 'ph':
      return const SensorStyle(
        icon: Icons.science_outlined,
        color: Color(0xFF7B61A8),
        background: Color(0xFFF2EEFA),
        description: 'Mesure l’acidité du sol.',
        min: 5.5,
        max: 7.5,
      );
    default:
      return const SensorStyle(
        icon: Icons.sensors_rounded,
        color: Color(0xFF438B5A),
        background: Color(0xFFE8F5E9),
        description:
            'Affiche la dernière mesure transmise par ce capteur.',
      );
  }
}

bool isSensorValueNormal(double value, String type) {
  final style = sensorStyle(type);
  if (style.min != null && value < style.min!) return false;
  if (style.max != null && value > style.max!) return false;
  return true;
}

String sensorStatusLabel(double? value, String type) {
  if (value == null) return 'Aucune donnée';
  return isSensorValueNormal(value, type) ? 'Normal' : 'Hors plage';
}

String sensorUnitFallback(String type) {
  switch (normalizeSensorType(type)) {
    case 'temperature':
    case 'airtemperature':
    case 'soiltemperature':
      return '°C';
    case 'humidity':
    case 'airhumidity':
    case 'soilhumidity':
    case 'soilmoisture':
    case 'waterlevel':
      return '%';
    case 'light':
    case 'lightintensity':
    case 'luminosity':
      return 'lux';
    case 'co2':
    case 'carbondioxide':
      return 'ppm';
    default:
      return '';
  }
}
