import 'package:material_ui/material_ui.dart';

import '../models/api_models.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../utils/sensor_presentation.dart';
import '../widgets/line_chart.dart';
import '../widgets/state_views.dart';
import 'measurement_history_screen.dart';

/// Détail d'un capteur et de ses dernières mesures.
class SensorScreen extends StatefulWidget {
  const SensorScreen({
    super.key,
    required this.sensor,
    required this.deviceName,
  });

  final ApiSensor sensor;
  final String deviceName;

  @override
  State<SensorScreen> createState() => _SensorScreenState();
}

class _SensorScreenState extends State<SensorScreen> {
  static const Color pageBackground = Color(0xFFF8FBF7);
  static const Color darkGreen = Color(0xFF183D2B);

  List<ApiMeasurement> _measurements = const [];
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
        _measurements = measurements;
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

  @override
  Widget build(BuildContext context) {
    final latest = _measurements.isEmpty ? null : _measurements.first;
    final style = _style;
    final status = latest == null
        ? 'Aucune donnée'
        : isSensorValueNormal(latest.value, widget.sensor.type)
            ? 'Normal'
            : 'Hors plage';

    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: pageBackground,
        elevation: 0,
        foregroundColor: darkGreen,
        title: const Text(
          'Sensor details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFF2E7D32),
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: style.background,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(style.icon, color: style.color, size: 29),
                        ),
                        const Spacer(),
                        _StatusPill(status: status),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      widget.sensor.title,
                      style: const TextStyle(
                        color: darkGreen,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.deviceName,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Current measurement',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          latest == null
                              ? '—'
                              : formatNumber(latest.value, decimals: 1),
                          style: TextStyle(
                            color: style.color,
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Text(
                            _unit,
                            style: TextStyle(
                              color: style.color,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (latest != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: Text(
                              formatRelative(latest.measuredAt),
                              style: const TextStyle(
                                color: Colors.black45,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Sensor information',
                style: TextStyle(
                  color: darkGreen,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 11),
              Container(
                padding: const EdgeInsets.all(16),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  style.description,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Measurement history',
                style: TextStyle(
                  color: darkGreen,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 11),
              if (_loading)
                const LoadingView(message: 'Loading measurements…')
              else if (_error != null)
                ErrorView(message: _error!, onRetry: _load)
              else
                _buildChartCard(),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MeasurementHistoryScreen(
                          sensor: widget.sensor,
                          deviceName: widget.deviceName,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.history),
                  label: const Text('View Full History'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartCard() {
    final style = _style;
    final chronological = _measurements.take(20).toList().reversed.toList();
    final values = chronological.map((m) => m.value).toList();

    if (values.isEmpty) {
      return const EmptyView(
        icon: Icons.show_chart_rounded,
        title: 'No measurements yet',
        subtitle:
            'This sensor has not reported any value. Measurements will appear here automatically.',
      );
    }

    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final current = values.last;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SimpleLineChart(values: values, color: style.color),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'Earlier',
                style: TextStyle(color: Colors.black45, fontSize: 11),
              ),
              Text(
                'Latest',
                style: TextStyle(color: Colors.black45, fontSize: 11),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  label: 'Minimum',
                  value: '${formatStatValue(minValue)} $_unit',
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Maximum',
                  value: '${formatStatValue(maxValue)} $_unit',
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Current',
                  value: '${formatStatValue(current)} $_unit',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isNormal = status == 'Normal';
    final color =
        isNormal ? const Color(0xFF2E7D32) : const Color(0xFFB66A36);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, color: color, size: 8),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.black45, fontSize: 11),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF183D2B),
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
