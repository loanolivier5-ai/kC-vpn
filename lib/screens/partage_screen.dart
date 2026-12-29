import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class PartageScreen extends StatefulWidget {
  const PartageScreen({super.key});

  @override
  State<PartageScreen> createState() => _PartageScreenState();
}

class _PartageScreenState extends State<PartageScreen> {
  bool partageActif = false;
  String ipAppareil = '192.168.43.1'; // à remplacer par la vraie IP locale

  Future<void> _actualiserIp() async {
    // En pratique : récupérer l'IP réelle de l'appareil sur le réseau
    // local (ex: via le package network_info_plus).
    setState(() {});
  }

  void _copier(String valeur, String label) {
    Clipboard.setData(ClipboardData(text: valeur));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label copié')));
  }

  @override
  Widget build(BuildContext context) {
    final portHttp = 8080;
    final portSocks5 = 1080;

    return Scaffold(
      appBar: AppBar(title: const Text('Partager ma connexion')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: SwitchListTile(
              title: const Text('Partage de connexion'),
              value: partageActif,
              onChanged: (v) => setState(() => partageActif = v),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('IP de l\'appareil'),
                    subtitle: Text(ipAppareil),
                    trailing: Wrap(spacing: 4, children: [
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: _actualiserIp,
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy),
                        onPressed: () => _copier(ipAppareil, 'IP'),
                      ),
                    ]),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('HTTP/HTTPS (TCP)'),
                    subtitle: Text('$ipAppareil:$portHttp'),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy),
                      onPressed: () => _copier('$ipAppareil:$portHttp', 'Proxy HTTP'),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('SOCKS5 (TCP)'),
                    subtitle: Text('$ipAppareil:$portSocks5'),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy),
                      onPressed: () => _copier('$ipAppareil:$portSocks5', 'Proxy SOCKS5'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Comment partager :', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('1. Active le partage ci-dessus.'),
                  Text('2. Donne l\'IP et le port à ton ami.'),
                  Text('3. Il configure le proxy sur son appareil.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => launchUrl(
              Uri.parse(
                'https://wa.me/?text=${Uri.encodeComponent("Connecte-toi via mon partage KC-vpn : $ipAppareil:$portHttp")}',
              ),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.share),
            label: const Text('Inviter un ami'),
          ),
        ],
      ),
    );
  }
}
