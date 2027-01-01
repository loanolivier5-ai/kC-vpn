import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'utilisateurs_screen.dart';
import 'admin_dashboard_screen.dart';
import 'rentabilite_screen.dart';
import 'configuration_serveur_screen.dart';
import 'notifications_screen.dart';

/// Ouvre directement sur le Tableau de bord : c'est ce qui demande
/// une action qui doit se voir en premier. Les autres écrans restent
/// à une touche, dans une barre du bas plutôt qu'une liste à parcourir.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});
  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _onglet = 0;

  static const _ecrans = [
    AdminDashboardScreen(),
    UtilisateursScreen(),
    RentabiliteScreen(),
    ConfigurationServeurScreen(),
    NotificationsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _onglet, children: _ecrans),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _onglet,
        onDestinationSelected: (i) => setState(() => _onglet = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Tableau'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'Clients'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), label: 'Rentabilité'),
          NavigationDestination(icon: Icon(Icons.dns_outlined), label: 'Réglages'),
          NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'Notifs'),
        ],
      ),
    );
  }
}
