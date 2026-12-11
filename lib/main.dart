import 'package:material_ui/material_ui.dart';

import 'screens/dashboard_screen.dart';
import 'screens/devices_screen.dart';
import 'screens/history_overview_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/sign_in.dart';
import 'screens/sign_up.dart';

void main() {
  runApp(const SmartGreenhouseApp());
}

class SmartGreenhouseApp extends StatelessWidget {
  const SmartGreenhouseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Greenhouse',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FBF7),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E7D32),
        ),
      ),
      initialRoute: '/signin',
      routes: {
        '/signin': (_) => const SignInPage(),
        '/signup': (_) => const SignUpPage(),
        '/dashboard': (_) => const DashboardScreen(),
        '/devices': (_) => const DevicesScreen(),
        '/history': (_) => const HistoryOverviewScreen(),
        '/notifications': (_) => const NotificationsScreen(),
      },
    );
  }
}
