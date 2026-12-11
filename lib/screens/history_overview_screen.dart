import 'package:material_ui/material_ui.dart';

import '../models/api_models.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../utils/sensor_presentation.dart';
import '../widgets/app_bottom_navigation.dart';
import '../widgets/state_views.dart';
import 'measurement_history_screen.dart';

/// Vue globale de l'historique, tous capteurs confondus.
class HistoryOverviewScreen extends StatefulWidget {
  const HistoryOverviewScreen({super.key});

  @override
  State<HistoryOverviewScreen> createState() => _HistoryOverviewScreenState();
}

class _HistoryOverviewScreenState extends State<HistoryOverviewScreen> {
  static const Color green = Color(0xFF2E7D32);
  static const Color lightGreen = Color(0xFFE8F5E9);
  static const Color pageBackground = Color(0xFFF8FBF7);

  List<ApiDevice> _devices = const [];
  List<ApiSensor> _sensors = const [];
  List<ApiMeasurement> _measurements = const [];
  int? _deviceFilter;

  bool _loading = true;
  String? _error;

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
      final results = await Future.wait<dynamic>([
        ApiClient.fetchDevices(),
        ApiClient.fetchSensors(),
        ApiClient.fetchMeasurements(maxPages: 5),
      ]);

      if (!mounted) return;
      setState(() {
        _devices = results[0] as List<ApiDevice>;
        _sensors = results[1] as List<ApiSensor>;
        _measurements = results[2] as List<ApiMeasurement>;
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

  Map<int, ApiSensor> get _sensorById => {
        for (final sensor in _sensors) sensor.id: sensor,
      };

  Map<int, ApiDevice> get _deviceById => {
        for (final device in _devices) device.id: device,
      };

  List<ApiMeasurement> get _visibleMeasurements {
    final sensors = _sensorById;
    return _measurements.where((measurement) {
      final sensor = sensors[measurement.sensorId];
      if (sensor == null) return false;
      if (_deviceFilter == null) return true;
      return sensor.deviceId == _deviceFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final measurements = _visibleMeasurements;

    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        child: RefreshIndicator(
          color: green,
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              if (_loading)
                const LoadingView(message: 'Loading measurement history…')
              else if (_error != null)
                ErrorView(message: _error!, onRetry: _load)
              else ...[
                _buildFilters(),
                const SizedBox(height: 16),
                if (measurements.isEmpty)
                  const EmptyView(
                    icon: Icons.show_chart_rounded,
                    title: 'No measurements yet',
                    subtitle:
                        'Measurements sent by your sensors will be listed here.',
                  )
                else
                  ..._buildGroupedList(measurements),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 2),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Measurement history',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          '${_measurements.length} measurements from ${_sensors.length} sensors',
          style: const TextStyle(color: Colors.black54, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All devices'),
              selected: _deviceFilter == null,
              onSelected: (_) => setState(() => _deviceFilter = null),
              selectedColor: lightGreen,
              backgroundColor: Colors.white,
              side: BorderSide(
                color: _deviceFilter == null
                    ? green.withValues(alpha: 0.25)
                    : Colors.transparent,
              ),
              labelStyle: TextStyle(
                color: _deviceFilter == null ? green : Colors.black54,
                fontWeight:
                    _deviceFilter == null ? FontWeight.bold : FontWeight.w500,
                fontSize: 12,
              ),
              showCheckmark: false,
            ),
          ),
          ..._devices.map(
            (device) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(device.no),
                selected: _deviceFilter == device.id,
                onSelected: (_) =>
                    setState(() => _deviceFilter = device.id),
                selectedColor: lightGreen,
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: _deviceFilter == device.id
                      ? green.withValues(alpha: 0.25)
                      : Colors.transparent,
                ),
                labelStyle: TextStyle(
                  color: _deviceFilter == device.id ? green : Colors.black54,
                  fontWeight: _deviceFilter == device.id
                      ? FontWeight.bold
                      : FontWeight.w500,
                  fontSize: 12,
                ),
                showCheckmark: false,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGroupedList(List<ApiMeasurement> measurements) {
    final widgets = <Widget>[];
    String? currentDay;

    for (final measurement in measurements) {
      final sensor = _sensorById[measurement.sensorId];
      if (sensor == null) continue;
      final device = _deviceById[sensor.deviceId];
      final style = sensorStyle(sensor.type);

      final local = measurement.measuredAt.toLocal();
      final dayKey = '${local.year}-${local.month}-${local.day}';
      if (dayKey != currentDay) {
        currentDay = dayKey;
        widgets.add(
          Padding(
            padding: EdgeInsets.only(
              top: widgets.isEmpty ? 0 : 10,
              bottom: 8,
            ),
            child: Text(
              formatDayLabel(measurement.measuredAt),
              style: const TextStyle(
                color: Colors.black45,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }

      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MeasurementHistoryScreen(
                    sensor: sensor,
                    deviceName: device?.no ?? 'Greenhouse',
                  ),
                ),
              );
            },
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: style.background,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(style.icon, color: style.color, size: 21),
            ),
            title: Text(
              sensor.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            subtitle: Text(
              '${device?.no ?? 'Greenhouse'} · '
              '${formatClock(measurement.measuredAt)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
            trailing: Text(
              '${formatNumber(measurement.value, decimals: 1)} ${sensor.unit}',
              style: TextStyle(
                color: style.color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ),
      );
    }

    return widgets;
  }
}
