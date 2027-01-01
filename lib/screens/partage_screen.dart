import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/vpn_service.dart';

class PartageScreen extends StatefulWidget {
  const PartageScreen({super.key});
  @override
  State<PartageScreen> createState() => _PartageScreenState();
}

class _PartageScreenState extends State<PartageScreen> {
  bool partageActif = false;
  String ipAppareil = '';
  String erreurIp = '';
  bool chargementIp = false;

  Future<void> _actualiserIp() async {
    if (!partageActif) return;
    setState(() { chargementIp = true; erreurIp = ''; });
    try {
      final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
      String? ipTrouvee;
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback && addr.address != '10.0.2.15') {
            ipTrouvee = addr.address;
            break;
          }
        }
        if (ipTrouvee != null) break;
      }
      setState(() {
        ipAppareil = ipTrouvee ?? '';
        if (ipAppareil.isEmpty) erreurIp = 'IP non disponible sur ce réseau';
      });
    } catch (e) {
      setState(() { erreurIp = 'Impossible de lire l\'IP : $e'; });
    } finally {
      setState(() { chargementIp = false; });
    }
  }

  Future<void> _copier(String valeur, String label) async {
    if (valeur.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: valeur));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label copié : $valeur')));
  }

  @override
  Widget build(BuildContext context) {
    final vpn = context.watch<VpnService>();
    final portHttp = vpn.portHttpReel;
    final portSocks5 = vpn.portSocksReel;
    final vpnConnecte = vpn.estConnecte;

    final ipAffichee = !partageActif
        ? 'Désactivé'
        : chargementIp
            ? 'Recherche...'
            : erreurIp.isNotEmpty
                ? erreurIp
                : ipAppareil.isEmpty
                    ? 'Appuie sur Actualiser'
                    : ipAppareil;

    return Scaffold(
      appBar: AppBar(title: const Text('Partager ma connexion')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: SwitchListTile(
              title: const Text('Partage de connexion'),
              subtitle: Text(partageActif ? 'Activé' : 'Désactivé'),
              value: partageActif,
              onChanged: (v) async {
                setState(() => partageActif = v);
                if (v) {
                  if (!vpnConnecte) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Connecte d\'abord le VPN pour partager')),
                    );
                  }
                  await _actualiserIp();
                } else {
                  setState(() { ipAppareil = ''; erreurIp = ''; });
                }
              },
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
                    subtitle: Text(ipAffichee),
                    trailing: Wrap(spacing: 4, children: [
                      IconButton(icon: const Icon(Icons.refresh), onPressed: _actualiserIp),
                      if (partageActif && ipAppareil.isNotEmpty)
                        IconButton(icon: const Icon(Icons.copy), onPressed: () => _copier(ipAppareil, 'IP')),
                    ]),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('HTTP/HTTPS (TCP)'),
                    subtitle: Text(!partageActif ? 'Désactivé' : (portHttp == 0 ? 'Port non disponible' : '$ipAppareil:$portHttp')),
                    trailing: (partageActif && portHttp != 0 && ipAppareil.isNotEmpty)
                        ? IconButton(icon: const Icon(Icons.copy), onPressed: () => _copier('$ipAppareil:$portHttp', 'Proxy HTTP'))
                        : null,
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('SOCKS5 (TCP)'),
                    subtitle: Text(!partageActif ? 'Désactivé' : (portSocks5 == 0 ? 'Port non disponible' : '$ipAppareil:$portSocks5')),
                    trailing: (partageActif && portSocks5 != 0 && ipAppareil.isNotEmpty)
                        ? IconButton(icon: const Icon(Icons.copy), onPressed: () => _copier('$ipAppareil:$portSocks5', 'Proxy SOCKS5'))
                        : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Comment partager :', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('1. Connecte le VPN.'),
                  Text('2. Active le partage ci-dessus.'),
                  Text('3. Donne l\'IP et le port réel à ton ami.'),
                  Text('4. Il configure le proxy sur son appareil.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: (!partageActif || ipAppareil.isEmpty) ? null : () => launchUrl(
              Uri.parse('https://wa.me/?text=${Uri.encodeComponent("Connecte-toi via mon partage KC-VPN : $ipAppareil:$portHttp")}'),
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
