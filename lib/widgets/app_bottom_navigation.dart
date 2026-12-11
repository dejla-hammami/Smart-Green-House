import 'package:material_ui/material_ui.dart';

import 'account_sheet.dart';

/// Barre de navigation commune aux écrans principaux.
///
/// Les écrans sont adressés par des routes nommées déclarées dans `main.dart`,
/// ce qui évite les imports circulaires entre les pages.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({super.key, required this.currentIndex});

  final int currentIndex;

  static const Color green = Color(0xFF2E7D32);

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: green,
      unselectedItemColor: Colors.black45,
      backgroundColor: Colors.white,
      selectedFontSize: 11,
      unselectedFontSize: 11,
      onTap: (index) {
        if (index == currentIndex) return;

        switch (index) {
          case 0:
            Navigator.of(context).pushReplacementNamed('/dashboard');
            break;
          case 1:
            Navigator.of(context).pushReplacementNamed('/devices');
            break;
          case 2:
            Navigator.of(context).pushReplacementNamed('/history');
            break;
          case 3:
            showAccountSheet(context);
            break;
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_rounded),
          label: 'Accueil',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.devices_other_rounded),
          label: 'Serres',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.show_chart_rounded),
          label: 'Historique',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.settings_outlined),
          label: 'Compte',
        ),
      ],
    );
  }
}
