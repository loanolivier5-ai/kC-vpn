import 'package:flutter/material.dart';
import '../services/config_service.dart';

class ConfigurationServeurScreen extends StatefulWidget {
  const ConfigurationServeurScreen({super.key});

  @override
  State<ConfigurationServeurScreen> createState() => _ConfigurationServeurScreenState();
}

class _ConfigurationServeurScreenState extends State<ConfigurationServeurScreen> {
  final _config = ConfigService();
  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController();
  final _apiCtrl = TextEditingController();
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    _hostCtrl.text = await _config.getHost();
    _portCtrl.text = (await _config.getPortWireguard()).toString();
    _apiCtrl.text = await _config.getApiAdminUrl();
    setState(() => _chargement = false);
  }

  Future<void> _sauvegarder() async {
    await _config.sauvegarderConfig(
      host: _hostCtrl.text.trim(),
      portWireguard: int.tryParse(_portCtrl.text.trim()) ?? ConfigService.portWireguardParDefaut,
      apiAdminUrl: _apiCtrl.text.trim(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Configuration sauvegardée')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Configuration Serveur')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _hostCtrl,
              decoration: const InputDecoration(
                labelText: 'Host (domaine ou IP de ton serveur)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _portCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Port WireGuard'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _apiCtrl,
              decoration: const InputDecoration(labelText: 'URL API Admin'),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _sauvegarder,
                child: const Text('Sauvegarder'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
