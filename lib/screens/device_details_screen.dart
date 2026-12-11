import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/api_models.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../utils/sensor_presentation.dart';
import '../widgets/state_views.dart';
import 'sensor_screen.dart';

/// Détail d'une serre et de ses capteurs, alimenté par l'API.
class DeviceDetailsScreen extends StatefulWidget {
  const DeviceDetailsScreen({super.key, required this.device});

  final ApiDevice device;

  @override
  State<DeviceDetailsScreen> createState() => _DeviceDetailsScreenState();
}

class _DeviceDetailsScreenState extends State<DeviceDetailsScreen> {
  static const Color green = Color(0xFF2E7D32);
  static const Color pageBackground = Color(0xFFF8FBF7);
  static const Color darkGreen = Color(0xFF183D2B);

  late ApiDevice _device = widget.device;
  List<ApiSensor> _sensors = const [];
  List<ApiMeasurement> _measurements = const [];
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
        ApiClient.fetchDevice(_device.id),
        ApiClient.fetchSensors(),
        ApiClient.fetchMeasurements(maxPages: 5),
      ]);

      final device = results[0] as ApiDevice;
      final allSensors = results[1] as List<ApiSensor>;
      final allMeasurements = results[2] as List<ApiMeasurement>;

      final sensors = allSensors
          .where((sensor) => sensor.deviceId == device.id)
          .toList();
      final sensorIds = sensors.map((sensor) => sensor.id).toSet();
      final measurements = allMeasurements
          .where((measurement) => sensorIds.contains(measurement.sensorId))
          .toList();

      if (!mounted) return;
      setState(() {
        _device = device;
        _sensors = sensors;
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

  ApiMeasurement? _latestFor(ApiSensor sensor) {
    for (final measurement in _measurements) {
      if (measurement.sensorId == sensor.id) return measurement;
    }
    return null;
  }

  Future<void> _addSensor() async {
    final created = await showDialog<ApiSensor>(
      context: context,
      builder: (_) => _CreateSensorDialog(deviceId: _device.id),
    );

    if (created == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sensor "${created.title}" added.')),
    );
    await _load();
  }

  Future<void> _regenerateToken() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Regenerate token?'),
        content: const Text(
          'The previous device token will stop working immediately. '
          'Any device using it will need to be reconfigured.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Regenerate'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final token = await ApiClient.regenerateDeviceToken(_device.id);
      if (!mounted) return;
      await _showTokenDialog(token);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _editDevice() async {
    final updated = await showDialog<ApiDevice>(
      context: context,
      builder: (_) => _EditDeviceDialog(device: _device),
    );
    if (updated == null || !mounted) return;

    setState(() => _device = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Device updated.')),
    );
  }

  Future<void> _deleteDevice() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete greenhouse?'),
        content: Text(
          '"${_device.no}" and all of its sensors and measurements '
          'will be deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ApiClient.deleteDevice(_device.id);
      if (!mounted) return;
      Navigator.pop(context);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _showTokenDialog(String token) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New device token'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Copy this token now. It will not be displayed again.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F6F1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                token,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: token));
              if (!dialogContext.mounted || !mounted) return;
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Token copied to clipboard.')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: const Text('Copy'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = _device.isOnline;
    final statusColor = isOnline ? green : const Color(0xFFB66A36);

    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: pageBackground,
        elevation: 0,
        foregroundColor: darkGreen,
        title: const Text(
          'Device details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              switch (value) {
                case 'edit':
                  _editDevice();
                  break;
                case 'token':
                  _regenerateToken();
                  break;
                case 'delete':
                  _deleteDevice();
                  break;
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit device')),
              PopupMenuItem(
                value: 'token',
                child: Text('Regenerate token'),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete device',
                  style: TextStyle(color: Color(0xFFC62828)),
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: green,
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              _buildDeviceCard(statusColor),
              const SizedBox(height: 24),
              if (_loading)
                const LoadingView(message: 'Loading sensors…')
              else if (_error != null)
                ErrorView(message: _error!, onRetry: _load)
              else ...[
                const Text(
                  'Device information',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildInformationCard(),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Connected sensors',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${_sensors.length} sensors',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_sensors.isEmpty)
                  EmptyView(
                    icon: Icons.sensors_off_rounded,
                    title: 'No sensors yet',
                    subtitle: 'Add a sensor to start collecting measurements.',
                    action: FilledButton.icon(
                      onPressed: _addSensor,
                      style: FilledButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add sensor'),
                    ),
                  )
                else ...[
                  ..._sensors.map(_buildSensorCard),
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: _addSensor,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: green,
                      side: const BorderSide(color: Color(0xFFCDE3CF)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 19),
                    label: const Text('Add sensor'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceCard(Color statusColor) {
    final created = formatShortDay(_device.createdAt);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: green,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.eco_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.circle, color: statusColor, size: 8),
                    const SizedBox(width: 6),
                    Text(
                      _device.isOnline ? 'Online' : 'Offline',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            _device.no,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _device.displayLocation,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Added on $created',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildInformationCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.tag_rounded,
            label: 'Identifier',
            value: '#${_device.id}',
          ),
          const Divider(height: 22),
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: _device.displayLocation,
          ),
          const Divider(height: 22),
          _InfoRow(
            icon: Icons.sensors_rounded,
            label: 'Sensors',
            value: '${_sensors.length} connected',
          ),
          const Divider(height: 22),
          _InfoRow(
            icon: Icons.wifi_rounded,
            label: 'Connection',
            value: _device.isOnline ? 'Connected' : 'Not connected',
          ),
          const Divider(height: 22),
          _InfoRow(
            icon: Icons.schedule_rounded,
            label: 'Last seen',
            value: formatRelative(_device.lastSeenAt),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorCard(ApiSensor sensor) {
    final style = sensorStyle(sensor.type);
    final latest = _latestFor(sensor);
    final unit = sensor.unit.isEmpty
        ? sensorUnitFallback(sensor.type)
        : sensor.unit;
    final status = sensorStatusLabel(latest?.value, sensor.type);
    final isNormal = status == 'Normal';
    final value = latest == null
        ? '—'
        : '${formatNumber(latest.value, decimals: 1)} $unit';

    return InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SensorScreen(
              sensor: sensor,
              deviceName: _device.no,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 11),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: style.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(style.icon, color: style.color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sensor.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 7,
                        color: status == 'Aucune donnée' || latest == null
                            ? Colors.black26
                            : isNormal
                                ? green
                                : const Color(0xFFB66A36),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        latest == null ? 'No data' : status,
                        style: TextStyle(
                          color: latest == null || isNormal
                              ? (latest == null ? Colors.black45 : green)
                              : const Color(0xFFB66A36),
                          fontSize: 11,
                        ),
                      ),
                      if (latest != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          formatRelative(latest.measuredAt),
                          style: const TextStyle(
                            color: Colors.black38,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: TextStyle(
                color: style.color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.black26,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFF438B5A),
          size: 20,
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 13,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF183D2B),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

class _CreateSensorDialog extends StatefulWidget {
  const _CreateSensorDialog({required this.deviceId});

  final int deviceId;

  @override
  State<_CreateSensorDialog> createState() => _CreateSensorDialogState();
}

class _CreateSensorDialogState extends State<_CreateSensorDialog> {
  static const List<String> _types = [
    'Temperature',
    'Humidity',
    'Soil moisture',
    'Light',
    'CO2',
    'Water level',
    'pH',
  ];

  final _labelController = TextEditingController();
  final _unitController = TextEditingController();
  String _type = 'Temperature';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _unitController.text = sensorUnitFallback(_type);
  }

  @override
  void dispose() {
    _labelController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final unit = _unitController.text.trim();
    if (unit.isEmpty) {
      setState(() => _error = 'Please enter a unit.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final sensor = await ApiClient.createSensor(
        deviceId: widget.deviceId,
        type: _type,
        unit: unit,
        label: _labelController.text,
      );
      if (!mounted) return;
      Navigator.pop(context, sensor);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Unexpected error: $error';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add sensor'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Sensor type'),
              items: _types
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: Text(prettySensorType(type)),
                    ),
                  )
                  .toList(),
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value == null) return;
                      setState(() {
                        _type = value;
                        _unitController.text = sensorUnitFallback(value);
                      });
                    },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _labelController,
              decoration: const InputDecoration(
                labelText: 'Label (optional)',
                hintText: 'e.g. Zone A sensor',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _unitController,
              decoration: const InputDecoration(labelText: 'Unit'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(
                  color: Color(0xFFC62828),
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Add'),
        ),
      ],
    );
  }
}

class _EditDeviceDialog extends StatefulWidget {
  const _EditDeviceDialog({required this.device});

  final ApiDevice device;

  @override
  State<_EditDeviceDialog> createState() => _EditDeviceDialogState();
}

class _EditDeviceDialogState extends State<_EditDeviceDialog> {
  late final TextEditingController _nameController =
      TextEditingController(text: widget.device.no);
  late final TextEditingController _locationController =
      TextEditingController(text: widget.device.location ?? '');
  late bool _active = widget.device.isActive;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter a name.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final device = await ApiClient.updateDevice(
        widget.device.id,
        no: name,
        location: _locationController.text,
        isActive: _active,
      );
      if (!mounted) return;
      Navigator.pop(context, device);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Unexpected error: $error';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit device'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _locationController,
              decoration: const InputDecoration(labelText: 'Location'),
            ),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active', style: TextStyle(fontSize: 14)),
              subtitle: const Text(
                'Inactive devices are rejected by the API.',
                style: TextStyle(fontSize: 11),
              ),
              value: _active,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _active = value),
            ),
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(
                  color: Color(0xFFC62828),
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
