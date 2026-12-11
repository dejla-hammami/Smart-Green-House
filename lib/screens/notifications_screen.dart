import 'package:material_ui/material_ui.dart';

import '../models/api_models.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../utils/sensor_presentation.dart';
import '../widgets/state_views.dart';

/// Alertes dérivées des données de l'API.
///
/// L'API ne propose pas encore d'endpoint de notifications : cette page
/// calcule donc des alertes à partir des serres, capteurs, mesures et
/// commandes de l'utilisateur connecté.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color green = Color(0xFF2E7D32);
  static const Color darkGreen = Color(0xFF183D2B);
  static const Color pageBackground = Color(0xFFF8FBF7);
  static const Color lightGreen = Color(0xFFE8F5E9);

  String _selectedFilter = 'All';
  final Set<String> _readIds = <String>{};

  List<ApiDevice> _devices = const [];
  List<ApiSensor> _sensors = const [];
  List<ApiMeasurement> _measurements = const [];
  List<ApiCommand> _commands = const [];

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
        ApiClient.fetchCommands(),
      ]);

      if (!mounted) return;
      setState(() {
        _devices = results[0] as List<ApiDevice>;
        _sensors = results[1] as List<ApiSensor>;
        _measurements = results[2] as List<ApiMeasurement>;
        _commands = results[3] as List<ApiCommand>;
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

  List<_NotificationItem> get _derivedItems {
    final items = <_NotificationItem>[];
    final deviceById = _deviceById;
    final now = DateTime.now();

    // Dernière mesure par capteur.
    final latestBySensor = <int, ApiMeasurement>{};
    for (final measurement in _measurements) {
      if (!latestBySensor.containsKey(measurement.sensorId)) {
        latestBySensor[measurement.sensorId] = measurement;
      }
    }

    for (final sensor in _sensors) {
      final device = deviceById[sensor.deviceId];
      final latest = latestBySensor[sensor.id];
      final unit = sensor.unit.isEmpty
          ? sensorUnitFallback(sensor.type)
          : sensor.unit;
      final label = prettySensorType(sensor.type);

      if (latest == null) {
        items.add(
          _NotificationItem(
            id: 'sensor-${sensor.id}-empty',
            title: 'No data from $label',
            message: 'The sensor on ${device?.no ?? 'a device'} has not '
                'reported any measurement yet.',
            date: null,
            icon: Icons.sensors_off_rounded,
            color: const Color(0xFF4C86B8),
            sensorId: sensor.id,
          ),
        );
        continue;
      }

      final age = now.difference(latest.measuredAt.toLocal());
      if (age.inHours >= 24) {
        items.add(
          _NotificationItem(
            id: 'sensor-${sensor.id}-stale',
            title: 'No recent data from $label',
            message: 'Last measurement received ${formatRelative(latest.measuredAt)} '
                'on ${device?.no ?? 'a device'}.',
            date: latest.measuredAt,
            icon: Icons.hourglass_bottom_rounded,
            color: const Color(0xFFE58A32),
            sensorId: sensor.id,
          ),
        );
      } else if (!isSensorValueNormal(latest.value, sensor.type)) {
        items.add(
          _NotificationItem(
            id: 'sensor-${sensor.id}-range-${latest.id}',
            title: '$label out of range',
            message: '${device?.no ?? 'Greenhouse'} reports '
                '${formatNumber(latest.value, decimals: 1)} $unit, '
                'outside the usual range.',
            date: latest.measuredAt,
            icon: Icons.warning_amber_rounded,
            color: const Color(0xFFE58A32),
            sensorId: sensor.id,
          ),
        );
      }
    }

    for (final device in _devices) {
      if (!device.isActive) {
        items.add(
          _NotificationItem(
            id: 'device-${device.id}-inactive',
            title: 'Device disabled',
            message: '"${device.no}" is marked as inactive. '
                'Its tokens are rejected by the API.',
            date: device.lastSeenAt,
            icon: Icons.wifi_off_rounded,
            color: const Color(0xFFD45B5B),
          ),
        );
      }
    }

    for (final command in _commands.where((command) => command.isPending)) {
      final device = deviceById[command.deviceId];
      items.add(
        _NotificationItem(
          id: 'command-${command.id}',
          title: 'Command pending',
          message: '${command.actuator} ${command.action.toLowerCase()} '
              'on ${device?.no ?? 'a device'} is waiting to be executed.',
          date: command.createdAt,
          icon: Icons.bolt_rounded,
          color: const Color(0xFF4C86B8),
        ),
      );
    }

    items.sort((a, b) {
      final aDate = a.date;
      final bDate = b.date;
      if (aDate == null && bDate == null) return a.title.compareTo(b.title);
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });

    return items;
  }

  int get _unreadCount =>
      _derivedItems.where((item) => !_readIds.contains(item.id)).length;

  List<_NotificationItem> get _visibleItems {
    final items = _derivedItems;
    if (_selectedFilter == 'Unread') {
      return items.where((item) => !_readIds.contains(item.id)).toList();
    }
    return items;
  }

  void _markAllAsRead() {
    setState(() {
      _readIds.addAll(_derivedItems.map((item) => item.id));
    });
  }

  void _toggleRead(_NotificationItem item) {
    setState(() {
      if (!_readIds.add(item.id)) {
        _readIds.remove(item.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;
    final sensorById = _sensorById;

    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: pageBackground,
        elevation: 0,
        foregroundColor: darkGreen,
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllAsRead,
              child: const Text(
                'Mark all read',
                style: TextStyle(
                  color: green,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: green,
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: lightGreen,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      height: 45,
                      width: 45,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.notifications_active_outlined,
                        color: green,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _loading
                                ? 'Loading alerts…'
                                : '$_unreadCount unread '
                                    '${_unreadCount == 1 ? 'notification' : 'notifications'}',
                            style: const TextStyle(
                              color: darkGreen,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Alerts computed from your latest sensor data',
                            style: TextStyle(
                              color: Color(0xFF58715E),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (!_loading && _error == null) ...[
                Row(
                  children: [
                    _FilterButton(
                      label: 'All',
                      selected: _selectedFilter == 'All',
                      onTap: () => setState(() => _selectedFilter = 'All'),
                    ),
                    const SizedBox(width: 9),
                    _FilterButton(
                      label: 'Unread',
                      count: _unreadCount,
                      selected: _selectedFilter == 'Unread',
                      onTap: () => setState(() => _selectedFilter = 'Unread'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (_loading)
                const LoadingView(message: 'Checking your greenhouse…')
              else if (_error != null)
                ErrorView(message: _error!, onRetry: _load)
              else if (items.isEmpty)
                _buildEmptyState()
              else
                ...items.map((item) {
                  final sensor = item.sensorId == null
                      ? null
                      : sensorById[item.sensorId];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _NotificationCard(
                      item: item,
                      isRead: _readIds.contains(item.id),
                      sensorType: sensor?.type,
                      onTap: () => _toggleRead(item),
                    ),
                  );
                }),
              if (!_loading && _error == null) ...[
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: green, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'The API does not expose a notifications endpoint yet. '
                          'These alerts are derived from your devices, sensors, '
                          'measurements and pending commands.',
                          style: TextStyle(
                            color: Color(0xFF58715E),
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(Icons.notifications_none, size: 52, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          Text(
            _selectedFilter == 'Unread'
                ? 'No unread notifications'
                : 'No alerts right now',
            style: const TextStyle(
              color: darkGreen,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _selectedFilter == 'Unread'
                ? 'You are all caught up!'
                : 'All monitored values are within their usual range.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _NotificationItem {
  const _NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.date,
    required this.icon,
    required this.color,
    this.sensorId,
  });

  final String id;
  final String title;
  final String message;
  final DateTime? date;
  final IconData icon;
  final Color color;
  final int? sensorId;
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF2E7D32) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? const Color(0xFF2E7D32)
                : const Color(0xFFE1E9E1),
          ),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF183D2B),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (count != null && count! > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: Color(0xFF2E7D32),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.isRead,
    required this.onTap,
    this.sensorType,
  });

  final _NotificationItem item;
  final bool isRead;
  final VoidCallback onTap;
  final String? sensorType;

  @override
  Widget build(BuildContext context) {
    final style = sensorType == null ? null : sensorStyle(sensorType!);
    final icon = style?.icon ?? item.icon;
    final color = style?.color ?? item.color;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isRead ? Colors.white : const Color(0xFFF0F7F0),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: isRead
                ? const Color(0xFFEDF1ED)
                : const Color(0xFFD8EAD9),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            color: const Color(0xFF183D2B),
                            fontSize: 13,
                            fontWeight:
                                isRead ? FontWeight.w600 : FontWeight.bold,
                          ),
                        ),
                      ),
                      if (!isRead)
                        Container(
                          height: 8,
                          width: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2E7D32),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.message,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Text(
                        item.date == null
                            ? 'Waiting for data'
                            : formatRelative(item.date),
                        style: const TextStyle(
                          color: Colors.black38,
                          fontSize: 10,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        isRead ? 'Read' : 'Tap to mark read',
                        style: const TextStyle(
                          color: Color(0xFF2E7D32),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
