import 'package:flutter/material.dart';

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

  String selectedFilter = 'All';

  final List<_NotificationItem> notifications = [
    _NotificationItem(
      title: 'High temperature detected',
      message: 'Greenhouse temperature reached 32 °C. Check the ventilation.',
      time: 'Today, 10:45 AM',
      type: 'Warning',
      icon: Icons.thermostat,
      color: const Color(0xFFE58A32),
      isRead: false,
    ),
    _NotificationItem(
      title: 'Low soil moisture',
      message: 'Soil moisture is at 24%. Your plants may need watering.',
      time: 'Today, 09:20 AM',
      type: 'Warning',
      icon: Icons.water_drop_outlined,
      color: const Color(0xFFE58A32),
      isRead: false,
    ),
    _NotificationItem(
      title: 'Watering completed',
      message: 'The automatic watering cycle has been completed.',
      time: 'Yesterday, 06:30 PM',
      type: 'Success',
      icon: Icons.check_circle_outline,
      color: green,
      isRead: true,
    ),
    _NotificationItem(
      title: 'Device disconnected',
      message: 'The Watering System is currently offline.',
      time: 'Yesterday, 02:15 PM',
      type: 'Device',
      icon: Icons.wifi_off,
      color: const Color(0xFFD45B5B),
      isRead: true,
    ),
    _NotificationItem(
      title: 'Humidity is normal',
      message: 'Air humidity is within the recommended range.',
      time: 'Monday, 11:00 AM',
      type: 'Info',
      icon: Icons.air,
      color: const Color(0xFF4C86B8),
      isRead: true,
    ),
  ];

  int get unreadCount => notifications.where((item) => !item.isRead).length;

  List<_NotificationItem> get visibleNotifications {
    if (selectedFilter == 'Unread') {
      return notifications.where((item) => !item.isRead).toList();
    }
    return notifications;
  }

  void markAllAsRead() {
    setState(() {
      for (final item in notifications) {
        item.isRead = true;
      }
    });
  }

  void toggleRead(_NotificationItem item) {
    setState(() {
      item.isRead = !item.isRead;
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = visibleNotifications;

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
          if (unreadCount > 0)
            TextButton(
              onPressed: markAllAsRead,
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
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: Container(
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
                            '$unreadCount unread ${unreadCount == 1 ? 'notification' : 'notifications'}',
                            style: const TextStyle(
                              color: darkGreen,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Stay updated about your greenhouse',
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
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _FilterButton(
                    label: 'All',
                    selected: selectedFilter == 'All',
                    onTap: () => setState(() => selectedFilter = 'All'),
                  ),
                  const SizedBox(width: 9),
                  _FilterButton(
                    label: 'Unread',
                    count: unreadCount,
                    selected: selectedFilter == 'Unread',
                    onTap: () => setState(() => selectedFilter = 'Unread'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_none,
                            size: 52,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'No unread notifications',
                            style: TextStyle(
                              color: darkGreen,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'You are all caught up!',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _NotificationCard(
                          item: item,
                          onTap: () => toggleRead(item),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Container(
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
                        'These are sample notifications for the frontend. Push notifications and real sensor alerts will be connected later.',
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
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationItem {
  final String title;
  final String message;
  final String time;
  final String type;
  final IconData icon;
  final Color color;
  bool isRead;

  _NotificationItem({
    required this.title,
    required this.message,
    required this.time,
    required this.type,
    required this.icon,
    required this.color,
    required this.isRead,
  });
}

class _FilterButton extends StatelessWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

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
            color: selected ? const Color(0xFF2E7D32) : const Color(0xFFE1E9E1),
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
  final _NotificationItem item;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead ? Colors.white : const Color(0xFFF0F7F0),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: item.isRead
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
                color: item.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(item.icon, color: item.color, size: 22),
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
                                item.isRead ? FontWeight.w600 : FontWeight.bold,
                          ),
                        ),
                      ),
                      if (!item.isRead)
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
                        item.time,
                        style: const TextStyle(
                          color: Colors.black38,
                          fontSize: 10,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        item.isRead ? 'Read' : 'Tap to mark read',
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
