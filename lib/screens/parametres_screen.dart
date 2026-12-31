import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import 'partage_screen.dart';
import 'payload_screen.dart';
import 'support_screen.dart';
import 'parrainage_screen.dart';
import '../l10n/traductions.dart';

class ParametresScreen extends StatelessWidget {
  final String token;
  final int nombreParrains;
  final KCThemeMode modeTheme;
  final ValueChanged<KCThemeMode> onChangerTheme;
  final String langue;
  final ValueChanged<String> onChangerLangue;
  final bool estVersionAdmin;
  final VoidCallback? onOuvrirAdmin;

  const ParametresScreen({
    super.key,
    required this.token,
    required this.nombreParrains,
    required this.modeTheme,
    required this.onChangerTheme,
    required this.langue,
    required this.onChangerLangue,
    this.estVersionAdmin = false,
    this.onOuvrirAdmin,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('parametres'))),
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
    final atteint = nombreParrains >= 5;
    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Mon Code d\'activation'),
            subtitle: Text(token.isEmpty ? 'Aucun code - Commandez sur WhatsApp' : token),
            trailing: IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () {
                if (token.isEmpty) return;
                Clipboard.setData(ClipboardData(text: token));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Code copié')),
                );
              },
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Historique des recharges'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Historique disponible via WhatsApp : +237 679682272')),
              );
            },
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Parrainer un ami'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ParrainageScreen(token: token, nombreParrains: nombreParrains)),
            ),
            subtitle: Text(atteint ? 'Objectif atteint ! +1 Go à réclamer' : 'Parraine 5 amis = 1 Go gratuit'),
            trailing: Text('$nombreParrains/5',
                style: TextStyle(fontWeight: FontWeight.bold, color: atteint ? KCColors.green : Colors.grey)),
          ),
        ],
      ),
    );
  }

  Widget _carteConnexion(BuildContext context) {
    return Card(
      child: Column(children: [
      ListTile(
        title: const Text('Payload - comme NPV'),
        subtitle: const Text('Editer CONNECT / GET, [crlf], [host]'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PayloadScreen())),
      ),
      const Divider(height: 1),
      ListTile(
        title: const Text('Partager ma connexion'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PartageScreen()),
        ),
      ),
      ]),
    );
  }

  Widget _carteApparence(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            title: Text(Tr.t('theme')),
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
            title: Text(Tr.t('langue')),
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
        return Tr.t('clair');
      case KCThemeMode.sombre:
        return Tr.t('sombre');
      case KCThemeMode.systeme:
        return Tr.t('systeme');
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
          ListTile(
            title: const Text('À propos KC-vpn'),
            onTap: () => _ouvrirTexteLegal(context, 'À propos KC-vpn', 'KC-VPN est un service de connexion sécurisée par tunnel SSH, exploité au Cameroun. Commande via WhatsApp : +237 679682272.'),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text("Conditions d'utilisation"),
            onTap: () => _ouvrirTexteLegal(context, "Conditions d'utilisation", "En utilisant KC-VPN, vous acceptez les présentes conditions.\n\n1. Le code d'activation KC-XXXXXX est personnel et ne doit pas être partagé.\n2. Le forfait est valable 30 jours à partir de l'activation.\n3. Toute tentative de fraude, de contournement, de revente ou de modification du système entraîne la suspension immédiate du compte.\n\nEn cas de problème, suspension, révocation, ou interruption, aucun remboursement n'est effectué. Le paiement vaut acceptation."),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Politique de confidentialité'),
            onTap: () => _ouvrirTexteLegal(context, 'Politique de confidentialité', _texteConfidentialite),
          ),
          if (estVersionAdmin && onOuvrirAdmin != null) ...[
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

  void _ouvrirTexteLegal(BuildContext context, String titre, String texte) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(titre),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(texte),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Fermer')),
        ],
      ),
    );
  }

  static const String _texteConfidentialite = '''POLITIQUE DE CONFIDENTIALITÉ - KC-VPN

Conforme à la loi camerounaise n°2010/012 du 21 décembre 2010 relative à la cybersécurité et à la cybercriminalité, et à la loi n°2010/013 du 21 décembre 2010 régissant les communications électroniques au Cameroun.

1. DONNÉES COLLECTÉES
Nous collectons uniquement :
- L'identifiant de votre compte (code d'activation KC-XXXXXX)
- Le volume de données consommé (pour gérer votre quota)
Aucune autre donnée personnelle n'est collectée.

2. UTILISATION
Ces données servent uniquement à :
- Activer et gérer votre forfait
- Mesurer votre consommation restante
- Prévenir la fraude (1 bonus par appareil)

3. NON-REVENTE
Vos données ne sont jamais vendues, louées ou transmises à des tiers à des fins commerciales.

4. CONSERVATION
Les données sont conservées tant que votre compte est actif, puis supprimées.

5. VOS DROITS
Vous pouvez demander la suppression de votre compte via WhatsApp : +237 679682272.

6. CLAUSE DE NON-REMBOURSEMENT
En cas de problème, suspension, révocation, ou interruption, aucun remboursement n'est effectué. Le paiement vaut acceptation.

Contact : WhatsApp +237 679682272''';
}
