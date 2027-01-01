import 'package:flutter/material.dart';
import 'utilisateurs_screen.dart';
import 'admin_dashboard_screen.dart';
import 'rentabilite_screen.dart';
import 'configuration_serveur_screen.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin KC-vpn')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _carte(context, 'Dashboard', Icons.dashboard_outlined, const AdminDashboardScreen()),
          const SizedBox(height: 12),
          _carte(context, 'Utilisateurs', Icons.people_outline,
              const UtilisateursScreen()),
          const SizedBox(height: 12),
          _carte(context, 'Rentabilité', Icons.bar_chart,
              const RentabiliteScreen()),
          const SizedBox(height: 12),
          _carte(context, 'Configuration Serveur', Icons.dns_outlined,
              const ConfigurationServeurScreen()),
        ],
      ),
    );
  }

  Widget _carte(BuildContext context, String titre, IconData icone, Widget ecran) {
    return Card(
      child: ListTile(
        leading: Icon(icone),
        title: Text(titre),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ecran)),
      ),
    );
  }
}
