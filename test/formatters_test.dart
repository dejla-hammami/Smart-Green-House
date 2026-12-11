import 'package:flutter_test/flutter_test.dart';

import 'package:smart_greenhouse/utils/formatters.dart';
import 'package:smart_greenhouse/utils/sensor_presentation.dart';

void main() {
  test('formatNumber supprime les décimales inutiles', () {
    expect(formatNumber(25), '25');
    expect(formatNumber(25.44), '25.4');
    expect(formatNumber(double.nan), '—');
  });

  test('formatStatValue garde une décimale stable', () {
    expect(formatStatValue(7), '7.0');
    expect(formatStatValue(double.infinity), '—');
  });

  test('sensorUnitFallback fournit une unité par type', () {
    expect(sensorUnitFallback('temperature'), '°C');
    expect(sensorUnitFallback('soil_moisture'), '%');
    expect(sensorUnitFallback('co2'), 'ppm');
  });

  test('isSensorValueNormal applique les plages attendues', () {
    expect(isSensorValueNormal(25, 'temperature'), isTrue);
    expect(isSensorValueNormal(40, 'temperature'), isFalse);
  });
}
