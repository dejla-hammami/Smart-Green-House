
import 'package:flutter/material.dart';
import 'sensor_screen.dart';

class DeviceDetailsScreen extends StatelessWidget {
  final String name;
  final String location;
  final String type;
  final int sensorCount;
  final bool isOnline;
  final IconData icon;

  const DeviceDetailsScreen({
    super.key,
    required this.name,
    required this.location,
    required this.type,
    required this.sensorCount,
    required this.isOnline,
    required this.icon,
  });

  static const Color green = Color(0xFF2E7D32);
  static const Color pageBackground = Color(0xFFF8FBF7);

  List<_SensorInfo> get _sensors {
    if (name == 'Main Controller') {
      return const [
        _SensorInfo(
          name: 'Temperature',
          value: '25.5',
          unit: '°C',
          status: 'Normal',
          icon: Icons.thermostat_rounded,
          color: Color(0xFFE67E22),
        ),
        _SensorInfo(
          name: 'Air Humidity',
          value: '65',
          unit: '%',
          status: 'Normal',
          icon: Icons.water_drop_rounded,
          color: Color(0xFF2196F3),
        ),
        _SensorInfo(
          name: 'Soil Moisture',
          value: '42',
          unit: '%',
          status: 'Normal',
          icon: Icons.grass_rounded,
          color: Color(0xFF43A047),
        ),
        _SensorInfo(
          name: 'Light Intensity',
          value: '750',
          unit: 'lux',
          status: 'Normal',
          icon: Icons.wb_sunny_rounded,
          color: Color(0xFFF9A825),
        ),
      ];
    }

    if (name == 'Temperature Sensor') {
      return const [
        _SensorInfo(
          name: 'Temperature',
          value: '25.5',
          unit: '°C',
          status: 'Normal',
          icon: Icons.thermostat_rounded,
          color: Color(0xFFE67E22),
        ),
      ];
    }

    if (name == 'Soil Monitoring Unit') {
      return const [
        _SensorInfo(
          name: 'Soil Moisture',
          value: '42',
          unit: '%',
          status: 'Normal',
          icon: Icons.grass_rounded,
          color: Color(0xFF43A047),
        ),
        _SensorInfo(
          name: 'Soil Temperature',
          value: '21.0',
          unit: '°C',
          status: 'Normal',
          icon: Icons.device_thermostat_rounded,
          color: Color(0xFFE67E22),
        ),
      ];
    }

    return const [
      _SensorInfo(
        name: 'Water Level',
        value: '68',
        unit: '%',
        status: 'Offline',
        icon: Icons.water_rounded,
        color: Color(0xFF2196F3),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final statusColor =
    isOnline ? green : const Color(0xFFB66A36);

    final sensors = _sensors;

    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: pageBackground,
        elevation: 0,
        foregroundColor: const Color(0xFF183D2B),
        title: const Text(
          'Device details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDeviceCard(statusColor),
              const SizedBox(height: 24),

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
                    '${sensors.length} sensors',
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              ...sensors.map(
                    (sensor) => _buildSensorCard(context, sensor),
              ),

              const SizedBox(height: 14),

              const Text(
                'The values displayed on this page are sample data for the '
                    'frontend preview. They are not connected to real devices yet.',
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceCard(Color statusColor) {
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
                child: Icon(
                  icon,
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
                    Icon(
                      Icons.circle,
                      color: Colors.white,
                      size: 8,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isOnline ? 'Online' : 'Offline',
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
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            location,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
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
            icon: Icons.memory_rounded,
            label: 'Device type',
            value: type,
          ),
          const Divider(height: 22),
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: location.replaceFirst('Greenhouse · ', ''),
          ),
          const Divider(height: 22),
          _InfoRow(
            icon: Icons.sensors_rounded,
            label: 'Sensors',
            value: '$sensorCount connected',
          ),
          const Divider(height: 22),
          _InfoRow(
            icon: Icons.wifi_rounded,
            label: 'Connection',
            value: isOnline ? 'Connected' : 'Not connected',
          ),
        ],
      ),
    );
  }

  Widget _buildSensorCard(BuildContext context, _SensorInfo sensor) {
    return InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SensorScreen(
              sensorName: sensor.name,
              value: sensor.value,
              unit: sensor.unit,
              status: sensor.status,
              icon: sensor.icon,
              color: sensor.color,
              deviceName: name,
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
                color: sensor.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                sensor.icon,
                color: sensor.color,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sensor.name,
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
                        color: sensor.status == 'Normal'
                            ? green
                            : const Color(0xFFB66A36),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        sensor.status,
                        style: TextStyle(
                          color: sensor.status == 'Normal'
                              ? green
                              : const Color(0xFFB66A36),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Text(
              '${sensor.value} ${sensor.unit}',
              style: TextStyle(
                color: sensor.color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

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

class _SensorInfo {
  final String name;
  final String value;
  final String unit;
  final String status;
  final IconData icon;
  final Color color;

  const _SensorInfo({
    required this.name,
    required this.value,
    required this.unit,
    required this.status,
    required this.icon,
    required this.color,
  });
}
