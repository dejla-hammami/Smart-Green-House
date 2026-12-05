import 'package:flutter/material.dart';
import 'devices_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const Color green = Color(0xFF2E7D32);
  static const Color lightGreen = Color(0xFFE8F5E9);
  static const Color pageBackground = Color(0xFFF8FBF7);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildGreenhouseStatus(),
              const SizedBox(height: 26),
              _buildSectionTitle(context, 'Environment overview', 'Live values'),
              const SizedBox(height: 14),
              _buildSensorGrid(),
              const SizedBox(height: 26),
              _buildSectionTitle(context, 'Devices', 'View all'),
              const SizedBox(height: 14),
              _buildDevicesSummary(),
              const SizedBox(height: 26),
              _buildSectionTitle(context, 'Recent measurements', 'See history'),
              const SizedBox(height: 14),
              _buildRecentMeasurements(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(context),
    );
  }

  Widget _buildHeader() {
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
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Smart Greenhouse',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 3),
              Text(
                'Monitoring dashboard',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
            color: green,
            tooltip: 'Notifications',
          ),
        ),
        const SizedBox(width: 8),
        CircleAvatar(
          radius: 22,
          backgroundColor: lightGreen,
          child: const Icon(Icons.person_outline, color: green),
        ),
      ],
    );
  }

  Widget _buildGreenhouseStatus() {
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
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.wb_sunny_outlined, color: Colors.white70, size: 20),
              SizedBox(width: 8),
              Text(
                'YOUR GREENHOUSE',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
              Spacer(),
              _StatusPill(),
            ],
          ),
          SizedBox(height: 18),
          Text(
            'Everything is growing well!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Your greenhouse is connected and\nall monitored values are in a good range.',
            style: TextStyle(color: Colors.white70, height: 1.4, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title, String action) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        TextButton(
          onPressed: () {
            if (title == 'Devices') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const DevicesScreen()),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('This screen is coming soon.')),
              );
            }
          },
          style: TextButton.styleFrom(foregroundColor: green),
          child: Text(action),
        ),
      ],
    );
  }

  Widget _buildSensorGrid() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: const [
        _SensorCard(
          title: 'Temperature',
          value: '25.4',
          unit: '°C',
          subtitle: 'Normal range',
          icon: Icons.thermostat_rounded,
          color: Color(0xFFE87545),
          background: Color(0xFFFFF1EB),
        ),
        _SensorCard(
          title: 'Air humidity',
          value: '64',
          unit: '%',
          subtitle: 'Normal range',
          icon: Icons.water_drop_outlined,
          color: Color(0xFF3686C8),
          background: Color(0xFFEAF4FC),
        ),
        _SensorCard(
          title: 'Soil moisture',
          value: '72',
          unit: '%',
          subtitle: 'Good for plants',
          icon: Icons.grass_rounded,
          color: Color(0xFF659B48),
          background: Color(0xFFEDF5E8),
        ),
        _SensorCard(
          title: 'Light intensity',
          value: '850',
          unit: 'lux',
          subtitle: 'Good lighting',
          icon: Icons.light_mode_outlined,
          color: Color(0xFFC18A28),
          background: Color(0xFFFFF7E6),
        ),
      ],
    );
  }

  Widget _buildDevicesSummary() {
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
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Connected devices', style: TextStyle(fontWeight: FontWeight.w600)),
                SizedBox(height: 4),
                Text('All devices are working', style: TextStyle(color: Colors.black54, fontSize: 12)),
              ],
            ),
          ),
          const Text(
            '4 / 4',
            style: TextStyle(color: green, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentMeasurements() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          _MeasurementTile(
            icon: Icons.thermostat_rounded,
            color: Color(0xFFE87545),
            title: 'Temperature',
            value: '25.4 °C',
            time: 'Today, 10:30 AM',
          ),
          Divider(height: 1),
          _MeasurementTile(
            icon: Icons.water_drop_outlined,
            color: Color(0xFF3686C8),
            title: 'Air humidity',
            value: '64 %',
            time: 'Today, 10:28 AM',
          ),
          Divider(height: 1),
          _MeasurementTile(
            icon: Icons.grass_rounded,
            color: Color(0xFF659B48),
            title: 'Soil moisture',
            value: '72 %',
            time: 'Today, 10:25 AM',
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: 0,
      onTap: (index) {
        if (index == 1) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DevicesScreen()),
          );
        } else if (index == 2 || index == 3) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('This screen is coming soon.')),
          );
        }
      },
      type: BottomNavigationBarType.fixed,
      selectedItemColor: green,
      unselectedItemColor: Colors.black45,
      backgroundColor: Colors.white,
      selectedFontSize: 11,
      unselectedFontSize: 11,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.devices_other_rounded), label: 'Devices'),
        BottomNavigationBarItem(icon: Icon(Icons.show_chart_rounded), label: 'History'),
        BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), label: 'Settings'),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(30),
      ),
      child: const Row(
        children: [
          Icon(Icons.circle, color: Color(0xFF9BE7A1), size: 8),
          SizedBox(width: 6),
          Text('ONLINE', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _SensorCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color background;

  const _SensorCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.background,
  });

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
              decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(height: 13),
            Text(title, style: const TextStyle(color: Colors.black54, fontSize: 12)),
            const SizedBox(height: 5),
            RichText(
              text: TextSpan(
                style: const TextStyle(color: Colors.black87),
                children: [
                  TextSpan(text: value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
                  TextSpan(text: ' $unit', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Text(subtitle, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _MeasurementTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String time;

  const _MeasurementTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.time,
  });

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
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 4),
                Text(time, style: const TextStyle(color: Colors.black45, fontSize: 11)),
              ],
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}
