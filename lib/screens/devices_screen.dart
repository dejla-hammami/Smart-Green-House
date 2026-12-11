import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/api_models.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../widgets/app_bottom_navigation.dart';
import '../widgets/state_views.dart';
import 'device_details_screen.dart';

/// Liste des serres de l'utilisateur connecté.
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

  List<ApiDevice> _devices = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final devices = await ApiClient.fetchDevices();
      if (!mounted) return;
      setState(() {
        _devices = devices;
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

  List<ApiDevice> get _filteredDevices {
    final query = _searchController.text.trim().toLowerCase();
    return _devices.where((device) {
      final name = device.no.toLowerCase();
      final location = (device.location ?? '').toLowerCase();
      final matchesSearch =
          query.isEmpty || name.contains(query) || location.contains(query);
      final matchesFilter = _selectedFilter == 'All' ||
          (_selectedFilter == 'Online' && device.isOnline) ||
          (_selectedFilter == 'Offline' && !device.isOnline);
      return matchesSearch && matchesFilter;
    }).toList();
  }

  Future<void> _createDevice() async {
    final created = await showDialog<ApiDevice>(
      context: context,
      builder: (_) => const _CreateDeviceDialog(),
    );

    if (created == null || !mounted) return;

    await _load();
    if (!mounted) return;

    if (created.plainApiToken != null) {
      await _showTokenDialog(
        title: 'Device token',
        deviceName: created.no,
        token: created.plainApiToken!,
      );
    }
  }

  Future<void> _showTokenDialog({
    required String title,
    required String deviceName,
    required String token,
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Copy this token now for "$deviceName". '
              'It will not be displayed again.',
              style: const TextStyle(fontSize: 13),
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

  Future<void> _openDevice(ApiDevice device) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DeviceDetailsScreen(device: device),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final devices = _filteredDevices;
    final onlineCount = _devices.where((device) => device.isOnline).length;

    return Scaffold(
      backgroundColor: pageBackground,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _createDevice,
        backgroundColor: green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New greenhouse'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: green,
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              if (_loading)
                const LoadingView(message: 'Loading your devices…')
              else if (_error != null)
                ErrorView(message: _error!, onRetry: _load)
              else ...[
                _buildSummary(onlineCount),
                const SizedBox(height: 26),
                const Text(
                  'Your devices',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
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
                if (_devices.isEmpty)
                  EmptyView(
                    icon: Icons.add_home_work_outlined,
                    title: 'No greenhouse yet',
                    subtitle:
                        'Create your first greenhouse to receive sensor data.',
                    action: FilledButton.icon(
                      onPressed: _createDevice,
                      style: FilledButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Create greenhouse'),
                    ),
                  )
                else if (devices.isEmpty)
                  _buildEmptyState()
                else
                  ...devices.map(
                    (device) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _DeviceCard(
                        device: device,
                        onTap: () => _openDevice(device),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavigation(currentIndex: 1),
    );
  }

  Widget _buildHeader() {
    final user = ApiClient.currentUser;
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
          onPressed: () => Navigator.pushNamed(context, '/notifications'),
          tooltip: 'Notifications',
          icon: const Icon(Icons.notifications_none_rounded, color: green),
        ),
        CircleAvatar(
          radius: 20,
          backgroundColor: lightGreen,
          child: user == null
              ? const Icon(Icons.person_outline, color: green)
              : Text(
                  user.initials,
                  style: const TextStyle(
                    color: green,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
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
              color: selected
                  ? green.withValues(alpha: 0.25)
                  : Colors.transparent,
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
    return const EmptyView(
      icon: Icons.search_off_rounded,
      title: 'No devices found',
      subtitle: 'Try another search or filter.',
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device, required this.onTap});

  final ApiDevice device;
  final VoidCallback onTap;

  static const Color green = Color(0xFF2E7D32);

  @override
  Widget build(BuildContext context) {
    final isOnline = device.isOnline;
    final statusColor = isOnline ? green : const Color(0xFFB66A36);
    final statusBackground = isOnline
        ? const Color(0xFFE8F5E9)
        : const Color(0xFFFFF1E7);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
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
                child: const Icon(
                  Icons.eco_rounded,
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
                      device.no,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      device.displayLocation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                          '${device.sensorIds.length} sensors',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            device.lastSeenAt == null
                                ? 'No data yet'
                                : 'Seen ${formatRelative(device.lastSeenAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                          isOnline ? 'Online' : 'Offline',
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

class _CreateDeviceDialog extends StatefulWidget {
  const _CreateDeviceDialog();

  @override
  State<_CreateDeviceDialog> createState() => _CreateDeviceDialogState();
}

class _CreateDeviceDialogState extends State<_CreateDeviceDialog> {
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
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
      final device = await ApiClient.createDevice(
        no: name,
        location: _locationController.text,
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
      title: const Text('New greenhouse'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'e.g. Main Greenhouse',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _locationController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (!_saving) _submit();
            },
            decoration: const InputDecoration(
              labelText: 'Location (optional)',
              hintText: 'e.g. Garden · Zone A',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(color: Color(0xFFC62828), fontSize: 12),
            ),
          ],
        ],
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
              : const Text('Create'),
        ),
      ],
    );
  }
}
