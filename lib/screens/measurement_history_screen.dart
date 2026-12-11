import 'package:material_ui/material_ui.dart';

import '../models/api_models.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../utils/sensor_presentation.dart';
import '../widgets/line_chart.dart';
import '../widgets/state_views.dart';

/// Historique complet des mesures d'un capteur, filtré par période côté client.
class MeasurementHistoryScreen extends StatefulWidget {
  const MeasurementHistoryScreen({
    super.key,
    required this.sensor,
    required this.deviceName,
  });

  final ApiSensor sensor;
  final String deviceName;

  @override
  State<MeasurementHistoryScreen> createState() =>
      _MeasurementHistoryScreenState();
}

class _MeasurementHistoryScreenState extends State<MeasurementHistoryScreen> {
  static const Color pageBackground = Color(0xFFF8FBF7);
  static const Color darkGreen = Color(0xFF183D2B);
  static const Color green = Color(0xFF2E7D32);

  String _selectedPeriod = 'Day';
  List<ApiMeasurement> _all = const [];
  bool _loading = true;
  String? _error;

  SensorStyle get _style => sensorStyle(widget.sensor.type);

  String get _unit => widget.sensor.unit.isEmpty
      ? sensorUnitFallback(widget.sensor.type)
      : widget.sensor.unit;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final measurements =
          await ApiClient.fetchMeasurementsForSensor(widget.sensor.id);
      if (!mounted) return;
      setState(() {
        _all = measurements;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Unexpected error: $error';
        _loading = false;
      });
    }
  }

  Duration get _periodDuration {
    switch (_selectedPeriod) {
      case 'Week':
        return const Duration(days: 7);
      case 'Month':
        return const Duration(days: 30);
      default:
        return const Duration(hours: 24);
    }
  }

  List<ApiMeasurement> get _periodMeasurements {
    final cutoff = DateTime.now().subtract(_periodDuration);
    return _all
        .where((measurement) => measurement.measuredAt.isAfter(cutoff))
        .toList();
  }

  List<double> get _values =>
      _periodMeasurements.map((measurement) => measurement.value).toList();

  List<double> _downsample(List<double> values, {int maxPoints = 24}) {
    if (values.length <= maxPoints) return values;

    final result = <double>[];
    final bucketSize = values.length / maxPoints;
    for (var i = 0; i < maxPoints; i++) {
      final start = (i * bucketSize).floor();
      final rawEnd = ((i + 1) * bucketSize).ceil();
      final end = rawEnd <= start
          ? start + 1
          : (rawEnd > values.length ? values.length : rawEnd);
      final bucket = values.sublist(start, end);
      final average = bucket.reduce((a, b) => a + b) / bucket.length;
      result.add(average);
    }
    return result;
  }

  List<String> get _labels {
    final now = DateTime.now();
    final start = now.subtract(_periodDuration);
    final count = 5;
    return List.generate(count, (index) {
      final ratio = index / (count - 1);
      final moment = start.add(
        Duration(
          milliseconds: (_periodDuration.inMilliseconds * ratio).round(),
        ),
      );
      return _selectedPeriod == 'Day'
          ? formatClock(moment)
          : formatShortDay(moment);
    });
  }

  @override
  Widget build(BuildContext context) {
    final measurements = _periodMeasurements;
    final chronological = measurements.reversed.toList();
    final chartValues = _downsample(
      chronological.map((measurement) => measurement.value).toList(),
    );

    final values = _values;
    final minValue =
        values.isEmpty ? null : values.reduce((a, b) => a < b ? a : b);
    final maxValue =
        values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b);
    final average = values.isEmpty
        ? null
        : values.reduce((a, b) => a + b) / values.length;

    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: pageBackground,
        elevation: 0,
        foregroundColor: darkGreen,
        title: const Text(
          'Measurement history',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: green,
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              _buildHeaderCard(measurements),
              const SizedBox(height: 22),
              const Text(
                'Select period',
                style: TextStyle(
                  color: darkGreen,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _buildPeriodSelector(),
              const SizedBox(height: 20),
              if (_loading)
                const LoadingView(message: 'Loading measurements…')
              else if (_error != null)
                ErrorView(message: _error!, onRetry: _load)
              else if (measurements.isEmpty)
                EmptyView(
                  icon: Icons.show_chart_rounded,
                  title: 'No measurements for this period',
                  subtitle:
                      'No value was recorded during the selected period. '
                      'Try another period or check back later.',
                )
              else ...[
                const Text(
                  'Measurement chart',
                  style: TextStyle(
                    color: darkGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildChartCard(chartValues),
                const SizedBox(height: 20),
                const Text(
                  'Statistics',
                  style: TextStyle(
                    color: darkGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatisticCard(
                      title: 'Minimum',
                      value: '${formatStatValue(minValue!)} $_unit',
                      color: const Color(0xFF2196F3),
                    ),
                    const SizedBox(width: 9),
                    _StatisticCard(
                      title: 'Average',
                      value: '${formatStatValue(average!)} $_unit',
                      color: green,
                    ),
                    const SizedBox(width: 9),
                    _StatisticCard(
                      title: 'Maximum',
                      value: '${formatStatValue(maxValue!)} $_unit',
                      color: const Color(0xFFE67E22),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Recent measurements',
                  style: TextStyle(
                    color: darkGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                _buildRecentList(measurements),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.cloud_done_outlined,
                      color: Color(0xFF2E7D32),
                      size: 19,
                    ),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'These measurements are loaded from the Smart Greenhouse API '
                        'and belong to your account.',
                        style: TextStyle(
                          color: Color(0xFF315B3B),
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(List<ApiMeasurement> measurements) {
    final latest = measurements.isEmpty ? null : measurements.first;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _style.background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_style.icon, color: _style.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.sensor.title,
                  style: const TextStyle(
                    color: darkGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.deviceName,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                latest == null
                    ? '—'
                    : '${formatNumber(latest.value, decimals: 1)} $_unit',
                style: TextStyle(
                  color: _style.color,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (latest != null) ...[
                const SizedBox(height: 3),
                Text(
                  formatRelative(latest.measuredAt),
                  style: const TextStyle(
                    color: Colors.black45,
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: ['Day', 'Week', 'Month'].map((period) {
          final selected = _selectedPeriod == period;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedPeriod = period),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFFE8F5E9)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  period,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected ? green : Colors.black54,
                    fontWeight:
                        selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildChartCard(List<double> chartValues) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          SimpleLineChart(
            values: chartValues,
            color: _style.color,
            height: 190,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _labels
                .map(
                  (label) => Text(
                    label,
                    style: const TextStyle(
                      color: Colors.black45,
                      fontSize: 10,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentList(List<ApiMeasurement> measurements) {
    final recent = measurements.take(12).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          for (var i = 0; i < recent.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              dense: true,
              leading: CircleAvatar(
                radius: 17,
                backgroundColor: _style.background,
                child: Icon(
                  _style.icon,
                  size: 18,
                  color: _style.color,
                ),
              ),
              title: Text(
                formatMeasurementTime(recent[i].measuredAt),
                style: const TextStyle(
                  color: darkGreen,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              trailing: Text(
                '${formatNumber(recent[i].value, decimals: 1)} $_unit',
                style: TextStyle(
                  color: _style.color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatisticCard extends StatelessWidget {
  const _StatisticCard({
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
