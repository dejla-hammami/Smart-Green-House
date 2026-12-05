import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'device_details_screen.dart';

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  static const Color green = Color(0xFF2E7D32);
  static const Color lightGreen = Color(0xFFE8F5E9);
  static const Color pageBackground = Color(0xFFF8FBF7);

  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All';

  final List<_Device> _devices = const [
    _Device(
      name: 'Main Controller',
      location: 'Greenhouse · Central unit',
      type: 'ESP32',
      sensors: 4,
      isOnline: true,
      icon: Icons.developer_board_rounded,
    ),
    _Device(
      name: 'Temperature Sensor',
      location: 'Greenhouse · Zone A',
      type: 'DHT22',
      sensors: 1,
      isOnline: true,
      icon: Icons.thermostat_rounded,
    ),
    _Device(
      name: 'Soil Monitoring Unit',
      location: 'Greenhouse · Zone B',
      type: 'ESP8266',
      sensors: 2,
      isOnline: true,
      icon: Icons.grass_rounded,
    ),
    _Device(
      name: 'Watering System',
      location: 'Greenhouse · Irrigation area',
      type: 'Relay Module',
      sensors: 1,
      isOnline: false,
      icon: Icons.water_drop_rounded,
    ),
  ];

  List<_Device> get _filteredDevices {
    final query = _searchController.text.trim().toLowerCase();
    return _devices.where((device) {
      final matchesSearch = device.name.toLowerCase().contains(query) ||
          device.location.toLowerCase().contains(query) ||
          device.type.toLowerCase().contains(query);
      final matchesFilter = _selectedFilter == 'All' ||
          (_selectedFilter == 'Online' && device.isOnline) ||
          (_selectedFilter == 'Offline' && !device.isOnline);
      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onlineCount = _devices.where((device) => device.isOnline).length;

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
              _buildSummary(onlineCount),
              const SizedBox(height: 26),
              const Text(
                'Your devices',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Manage and monitor your greenhouse equipment.',
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 18),
              _buildSearchField(),
              const SizedBox(height: 14),
              _buildFilters(),
              const SizedBox(height: 18),
              ..._filteredDevices.map(
                (device) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _DeviceCard(device: device),
                ),
              ),
              if (_filteredDevices.isEmpty) _buildEmptyState(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: lightGreen,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.eco_rounded, color: green, size: 27),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Smart Greenhouse',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 3),
              Text(
                'Device management',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {},
          tooltip: 'Notifications',
          icon: const Icon(Icons.notifications_none_rounded, color: green),
        ),
        const CircleAvatar(
          radius: 20,
          backgroundColor: lightGreen,
          child: Icon(Icons.person_outline, color: green),
        ),
      ],
    );
  }

  Widget _buildSummary(int onlineCount) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: green,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.devices_other_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Connected devices',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '$onlineCount of ${_devices.length} devices online',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.wifi_rounded, color: Colors.white70, size: 25),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search devices...',
        hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
        prefixIcon: const Icon(Icons.search_rounded, color: green),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Row(
      children: ['All', 'Online', 'Offline'].map((filter) {
        final selected = _selectedFilter == filter;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(filter),
            selected: selected,
            onSelected: (_) => setState(() => _selectedFilter = filter),
            selectedColor: lightGreen,
            backgroundColor: Colors.white,
            side: BorderSide(
              color: selected ? green.withValues(alpha: 0.25) : Colors.transparent,
            ),
            labelStyle: TextStyle(
              color: selected ? green : Colors.black54,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              fontSize: 12,
            ),
            showCheckmark: false,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 35, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off_rounded, color: Colors.black38, size: 38),
          SizedBox(height: 10),
          Text(
            'No devices found',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text(
            'Try another search or filter.',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return BottomNavigationBar(
      currentIndex: 1,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: green,
      unselectedItemColor: Colors.black45,
      backgroundColor: Colors.white,
      selectedFontSize: 11,
      unselectedFontSize: 11,
      onTap: (index) {
        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
          );
        } else if (index == 2 || index == 3) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('This screen is coming soon.')),
          );
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.devices_other_rounded),
          label: 'Devices',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.show_chart_rounded),
          label: 'History',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.settings_outlined),
          label: 'Settings',
        ),
      ],
    );
  }
}

class _Device {
  final String name;
  final String location;
  final String type;
  final int sensors;
  final bool isOnline;
  final IconData icon;

  const _Device({
    required this.name,
    required this.location,
    required this.type,
    required this.sensors,
    required this.isOnline,
    required this.icon,
  });
}

class _DeviceCard extends StatelessWidget {
  final _Device device;

  const _DeviceCard({required this.device});

  static const Color green = Color(0xFF2E7D32);

  @override
  Widget build(BuildContext context) {
    final statusColor = device.isOnline ? green : const Color(0xFFB66A36);
    final statusBackground = device.isOnline
        ? const Color(0xFFE8F5E9)
        : const Color(0xFFFFF1E7);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DeviceDetailsScreen(
                name: device.name,
                location: device.location,
                type: device.type,
                sensorCount: device.sensors,
                isOnline: device.isOnline,
                icon: device.icon,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(device.icon, color: green, size: 25),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      device.location,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        const Icon(
                          Icons.sensors_rounded,
                          size: 14,
                          color: Colors.black45,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${device.sensors} sensors',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          device.type,
                          style: const TextStyle(
                            color: Colors.black45,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusBackground,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 7, color: statusColor),
                        const SizedBox(width: 5),
                        Text(
                          device.isOnline ? 'Online' : 'Offline',
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.black38,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
