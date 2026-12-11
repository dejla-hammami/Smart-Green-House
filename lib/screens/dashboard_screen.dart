import 'package:material_ui/material_ui.dart';

import '../models/api_models.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../utils/sensor_presentation.dart';
import '../widgets/account_sheet.dart';
import '../widgets/app_bottom_navigation.dart';
import '../widgets/state_views.dart';

/// Tableau de bord alimenté par l'API (`/api/devices`, `/api/sensors`,
/// `/api/measurements`).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const Color green = Color(0xFF2E7D32);
  static const Color lightGreen = Color(0xFFE8F5E9);
  static const Color pageBackground = Color(0xFFF8FBF7);

  List<ApiDevice> _devices = const [];
  List<ApiSensor> _sensors = const [];
  List<ApiMeasurement> _measurements = const [];
  Map<int, ApiDevice> _devicesById = const {};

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
        ApiClient.fetchMeasurements(maxPages: 3),
      ]);

      final devices = results[0] as List<ApiDevice>;
      final sensors = results[1] as List<ApiSensor>;
      final measurements = results[2] as List<ApiMeasurement>;

      if (ApiClient.currentUser == null) {
        try {
          await ApiClient.fetchMe();
        } on ApiException {
          // Le tableau de bord reste utilisable sans le profil détaillé.
        }
      }

      if (!mounted) return;
      setState(() {
        _devices = devices;
        _sensors = sensors;
        _measurements = measurements;
        _devicesById = {for (final device in devices) device.id: device};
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

  ApiMeasurement? _latestFor(ApiSensor sensor) {
    for (final measurement in _measurements) {
      if (measurement.sensorId == sensor.id) return measurement;
    }
    return null;
  }

  int get _onlineCount => _devices.where((device) => device.isOnline).length;

  List<({ApiSensor sensor, ApiMeasurement? latest})> get _readings {
    return _sensors
        .map((sensor) => (sensor: sensor, latest: _latestFor(sensor)))
        .toList()
      ..sort((a, b) {
        final aDate = a.latest?.measuredAt;
        final bDate = b.latest?.measuredAt;
        if (aDate == null && bDate == null) {
          return a.sensor.id.compareTo(b.sensor.id);
        }
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        return bDate.compareTo(aDate);
      });
  }

  int get _alertCount => _readings.where((reading) {
        final latest = reading.latest;
        if (latest == null) return false;
        return !isSensorValueNormal(latest.value, reading.sensor.type);
      }).length;

  @override
  Widget build(BuildContext context) {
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
              const SizedBox(height: 24),
              if (_loading)
                const LoadingView(message: 'Loading your greenhouse…')
              else if (_error != null)
                ErrorView(message: _error!, onRetry: _load)
              else ...[
                _buildGreenhouseStatus(),
                const SizedBox(height: 26),
                _buildSectionTitle(
                  'Environment overview',
                  'Live values',
                  onAction: () => Navigator.pushNamed(context, '/devices'),
                ),
                const SizedBox(height: 14),
                _buildSensorGrid(),
                const SizedBox(height: 26),
                _buildSectionTitle(
                  'Devices',
                  'View all',
                  onAction: () => Navigator.pushNamed(context, '/devices'),
                ),
                const SizedBox(height: 14),
                _buildDevicesSummary(),
                const SizedBox(height: 26),
                _buildSectionTitle(
                  'Recent measurements',
                  'See history',
                  onAction: () => Navigator.pushNamed(context, '/history'),
                ),
                const SizedBox(height: 14),
                _buildRecentMeasurements(),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 0),
    );
  }

  Widget _buildHeader() {
    final user = ApiClient.currentUser;
    final initials = user?.initials ?? '?';
    final name = user == null ? 'Smart Greenhouse' : 'Hello, ${user.firstName}';
    final hasAlerts = !_loading && _error == null && _alertCount > 0;

    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: lightGreen,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.eco_rounded, color: green, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Monitoring dashboard',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ),
        Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: IconButton(
                onPressed: () =>
                    Navigator.pushNamed(context, '/notifications'),
                icon: const Icon(Icons.notifications_none_rounded),
                color: green,
                tooltip: 'Notifications',
              ),
            ),
            if (hasAlerts)
              Positioned(
                right: 9,
                top: 8,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE87545),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: () => showAccountSheet(context),
          borderRadius: BorderRadius.circular(30),
          child: CircleAvatar(
            radius: 22,
            backgroundColor: lightGreen,
            child: initials == '?'
                ? const Icon(Icons.person_outline, color: green)
                : Text(
                    initials,
                    style: const TextStyle(
                      color: green,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildGreenhouseStatus() {
    final hasDevices = _devices.isNotEmpty;
    final alerts = _alertCount;

    final title = !hasDevices
        ? 'Add your first greenhouse'
        : alerts > 0
            ? '$alerts value${alerts == 1 ? '' : 's'} need attention'
            : 'Everything is growing well!';

    final description = !hasDevices
        ? 'Connect a greenhouse to start receiving sensor measurements.'
        : alerts > 0
            ? 'Some sensors are outside their usual range. '
                'Open a device to review the latest values.'
            : 'Your greenhouse is connected and all monitored values '
                'are in a good range.';

    final online = _onlineCount;
    final pillLabel = !hasDevices
        ? 'NO DEVICE'
        : online > 0
            ? 'ONLINE'
            : 'OFFLINE';
    final pillColor = !hasDevices
        ? const Color(0xFFFFD8A8)
        : online > 0
            ? const Color(0xFF9BE7A1)
            : const Color(0xFFFFC4A3);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: green,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: green.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.wb_sunny_outlined,
                  color: Colors.white70, size: 20),
              const SizedBox(width: 8),
              const Text(
                'YOUR GREENHOUSE',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    Icon(Icons.circle, color: pillColor, size: 8),
                    const SizedBox(width: 6),
                    Text(
                      pillLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            description,
            style: const TextStyle(
              color: Colors.white70,
              height: 1.4,
              fontSize: 13,
            ),
          ),
          if (hasDevices) ...[
            const SizedBox(height: 14),
            Text(
              '$online of ${_devices.length} devices online · '
              '${_sensors.length} sensors',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
    String title,
    String action, {
    required VoidCallback onAction,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(foregroundColor: green),
          child: Text(action),
        ),
      ],
    );
  }

  Widget _buildSensorGrid() {
    final readings = _readings;
    if (readings.isEmpty) {
      return EmptyView(
        icon: Icons.sensors_off_rounded,
        title: 'No sensors connected',
        subtitle: 'Open a device to add sensors and start collecting data.',
        action: TextButton.icon(
          onPressed: () => Navigator.pushNamed(context, '/devices'),
          icon: const Icon(Icons.devices_other_rounded, size: 18),
          label: const Text('Manage devices'),
        ),
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: readings.take(4).map((reading) {
        final sensor = reading.sensor;
        final style = sensorStyle(sensor.type);
        final latest = reading.latest;
        final value = latest == null
            ? '—'
            : formatNumber(latest.value, decimals: 1);
        final unit = sensor.unit.isEmpty
            ? sensorUnitFallback(sensor.type)
            : sensor.unit;
        final subtitle = latest == null
            ? 'Waiting for data'
            : isSensorValueNormal(latest.value, sensor.type)
                ? 'Normal range'
                : 'Out of range';
        final device = _devicesById[sensor.deviceId];
        final subtitleWithDevice =
            device == null ? subtitle : '${device.no} · $subtitle';

        return _SensorCard(
          title: prettySensorType(sensor.type),
          value: value,
          unit: unit,
          subtitle: subtitleWithDevice,
          icon: style.icon,
          color: style.color,
          background: style.background,
        );
      }).toList(),
    );
  }

  Widget _buildDevicesSummary() {
    final online = _onlineCount;
    final all = _devices.length;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.sensors_rounded, color: green),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Connected devices',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  all == 0
                      ? 'No device registered yet'
                      : online == all
                          ? 'All devices are working'
                          : '$online device${online == 1 ? '' : 's'} online',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$online / $all',
            style: const TextStyle(
              color: green,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentMeasurements() {
    final readingBySensor = <int, ApiSensor>{
      for (final sensor in _sensors) sensor.id: sensor,
    };

    final recent = _measurements
        .where((measurement) => readingBySensor.containsKey(measurement.sensorId))
        .take(5)
        .toList();

    if (recent.isEmpty) {
      return const EmptyView(
        icon: Icons.show_chart_rounded,
        title: 'No measurements yet',
        subtitle:
            'Measurements reported by your sensors will appear here automatically.',
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          for (var i = 0; i < recent.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            Builder(
              builder: (context) {
                final measurement = recent[i];
                final sensor = readingBySensor[measurement.sensorId]!;
                final style = sensorStyle(sensor.type);
                final unit = sensor.unit.isEmpty
                    ? sensorUnitFallback(sensor.type)
                    : sensor.unit;
                return _MeasurementTile(
                  icon: style.icon,
                  color: style.color,
                  title: prettySensorType(sensor.type),
                  value: '${formatNumber(measurement.value, decimals: 1)} $unit',
                  time: formatMeasurementTime(measurement.measuredAt),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _SensorCard extends StatelessWidget {
  const _SensorCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String title;
  final String value;
  final String unit;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.sizeOf(context).width - 52) / 2,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(height: 13),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            const SizedBox(height: 5),
            RichText(
              text: TextSpan(
                style: const TextStyle(color: Colors.black87),
                children: [
                  TextSpan(
                    text: value,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextSpan(
                    text: ' $unit',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MeasurementTile extends StatelessWidget {
  const _MeasurementTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.time,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  time,
                  style: const TextStyle(
                    color: Colors.black45,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
