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
  final _apiAdminCtrl = TextEditingController();
  final _apiClientCtrl = TextEditingController();
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    _hostCtrl.text = await _config.getHost();
    _portCtrl.text = (await _config.getPortSsh()).toString();
    _apiAdminCtrl.text = await _config.getApiAdminUrl();
    _apiClientCtrl.text = await _config.getApiClientUrl();
    setState(() => _chargement = false);
  }

  Future<void> _sauvegarder() async {
    await _config.sauvegarderConfig(
      host: _hostCtrl.text.trim(),
      portSsh: int.tryParse(_portCtrl.text.trim()) ?? ConfigService.portSshParDefaut,
      apiAdminUrl: _apiAdminCtrl.text.trim(),
      apiClientUrl: _apiClientCtrl.text.trim(),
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
                labelText: 'Host (IP du VPS ShaHaN)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _portCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Port SSH'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _apiAdminCtrl,
              decoration: const InputDecoration(labelText: 'URL API Admin ShaHaN'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _apiClientCtrl,
              decoration: const InputDecoration(labelText: 'URL API Client ShaHaN'),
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
