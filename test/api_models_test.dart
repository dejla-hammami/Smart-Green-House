import 'package:flutter_test/flutter_test.dart';

import 'package:smart_greenhouse/models/api_models.dart';

void main() {
  test('ApiDevice lit les IRIs et applique les valeurs par défaut', () {
    final device = ApiDevice.fromJson({
      'id': 1,
      'no': 'Serre A',
      'location': 'Jardin',
      'sensors': ['/api/sensors/3', '/api/sensors/4'],
      'commands': ['/api/commands/9'],
    });

    expect(device.id, 1);
    expect(device.no, 'Serre A');
    expect(device.displayLocation, 'Jardin');
    expect(device.isActive, isTrue);
    expect(device.sensorIds, [3, 4]);
    expect(device.commandIds, [9]);
    expect(device.lastSeenAt, isNull);
  });

  test('ApiMeasurement lit la relation sensor et la date', () {
    final measurement = ApiMeasurement.fromJson({
      'id': 10,
      'sensor': '/api/sensors/7',
      'value': 23.5,
      'measuredAt': '2026-12-11T10:30:00+00:00',
    });

    expect(measurement.id, 10);
    expect(measurement.sensorId, 7);
    expect(measurement.value, 23.5);
    expect(measurement.measuredAt.toUtc().hour, 10);
  });

  test('ApiCommand expose isPending', () {
    expect(ApiCommand.fromJson({'status': 'pending'}).isPending, isTrue);
    expect(ApiCommand.fromJson({'status': 'executed'}).isPending, isFalse);
  });

  test('prettySensorType produit des libellés lisibles', () {
    expect(prettySensorType('soil_moisture'), 'Humidité du sol');
    expect(prettySensorType('airTemperature'), 'Température');
    expect(prettySensorType('unknownSensor'), 'Unknown Sensor');
  });
}
