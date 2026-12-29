import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import 'partage_screen.dart';
import 'support_screen.dart';

class ParametresScreen extends StatelessWidget {
  final String token;
  final int nombreParrains;
  final KCThemeMode modeTheme;
  final ValueChanged<KCThemeMode> onChangerTheme;
  final String langue; // 'fr' ou 'en'
  final ValueChanged<String> onChangerLangue;
  final bool estVersionAdmin;
  final VoidCallback onOuvrirAdmin;

  const ParametresScreen({
    super.key,
    required this.token,
    required this.nombreParrains,
    required this.modeTheme,
    required this.onChangerTheme,
    required this.langue,
    required this.onChangerLangue,
    this.estVersionAdmin = false,
    required this.onOuvrirAdmin,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _titreSection('COMPTE'),
          _carteCompte(context),
          const SizedBox(height: 24),
          _titreSection('CONNEXION'),
          _carteConnexion(context),
          const SizedBox(height: 24),
          _titreSection('APPARENCE'),
          _carteApparence(context),
          const SizedBox(height: 24),
          _titreSection('AIDE'),
          _carteAide(context),
        ],
      ),
    );
  }

  Widget _titreSection(String titre) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(titre,
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
      );

  Widget _carteCompte(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Mon Token'),
            subtitle: Text(token),
            trailing: IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: token));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Token copié')),
                );
              },
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Historique des recharges'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // À brancher sur l'historique réel côté backend.
            },
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Parrainer un ami'),
            subtitle: const Text('Parraine 5 amis = 1 Go gratuit'),
            trailing: Text('$nombreParrains/5',
                style: const TextStyle(fontWeight: FontWeight.bold, color: KCColors.green)),
          ),
        ],
      ),
    );
  }

  Widget _carteConnexion(BuildContext context) {
    return Card(
      child: ListTile(
        title: const Text('Partager ma connexion'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PartageScreen()),
        ),
      ),
    );
  }

  Widget _carteApparence(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Thème'),
            subtitle: Text(_libelleTheme(modeTheme)),
            trailing: DropdownButton<KCThemeMode>(
              value: modeTheme,
              underline: const SizedBox(),
              items: KCThemeMode.values
                  .map((m) => DropdownMenuItem(value: m, child: Text(_libelleTheme(m))))
                  .toList(),
              onChanged: (m) {
                if (m != null) onChangerTheme(m);
              },
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Langue'),
            subtitle: Text(langue == 'fr' ? 'Français' : 'English'),
            trailing: DropdownButton<String>(
              value: langue,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'fr', child: Text('Français')),
                DropdownMenuItem(value: 'en', child: Text('English')),
              ],
              onChanged: (l) {
                if (l != null) onChangerLangue(l);
              },
            ),
          ),
        ],
      ),
    );
  }

  String _libelleTheme(KCThemeMode m) {
    switch (m) {
      case KCThemeMode.clair:
        return 'Clair';
      case KCThemeMode.sombre:
        return 'Sombre';
      case KCThemeMode.systeme:
        return 'Système';
    }
  }

  Widget _carteAide(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Support'),
            subtitle: const Text('+237 679682272'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SupportScreen()),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Chaîne WhatsApp KC-vpn'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => launchUrl(
              Uri.parse('https://wa.me/237679682272'),
              mode: LaunchMode.externalApplication,
            ),
          ),
          const Divider(height: 1),
          const ListTile(title: Text('À propos KC-vpn')),
          const Divider(height: 1),
          const ListTile(title: Text("Conditions d'utilisation")),
          const Divider(height: 1),
          const ListTile(title: Text('Politique de confidentialité')),
          if (estVersionAdmin) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Admin'),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOuvrirAdmin,
            ),
          ],
        ],
      ),
    );
  }
}
