import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PayloadScreen extends StatefulWidget {
  const PayloadScreen({super.key});
  @override State<PayloadScreen> createState() => _PayloadScreenState();
}

class _PayloadScreenState extends State<PayloadScreen> with SingleTickerProviderStateMixin {
  static const _cleHostMtn = 'kc_payload_host_mtn';
  static const _cleTplMtn = 'kc_payload_template_mtn';
  static const _cleHostOrange = 'kc_payload_host_orange';
  static const _cleTplOrange = 'kc_payload_template_orange';

  final _storage = const FlutterSecureStorage();
  late TabController _tab;

  final _hostMtnCtrl = TextEditingController();
  final _tplMtnCtrl = TextEditingController();
  final _hostOrangeCtrl = TextEditingController();
  final _tplOrangeCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _charger();
  }

  Future<void> _charger() async {
    _hostMtnCtrl.text = await _storage.read(key: _cleHostMtn) ?? 'yamo.mtn.cm:80';
    _tplMtnCtrl.text = await _storage.read(key: _cleTplMtn) ??
        'GET / HTTP/1.1[crlf]Host: [host][crlf][crlf]CONNECT [host_port] HTTP/1.1[crlf]Host: [host][crlf]Connection: Keep-Alive[crlf][crlf]';
    _hostOrangeCtrl.text = await _storage.read(key: _cleHostOrange) ?? '';
    _tplOrangeCtrl.text = await _storage.read(key: _cleTplOrange) ??
        'GET / HTTP/1.1[crlf]Host: [host][crlf][crlf]';
    setState(() {});
  }

  Future<void> _sauvegarder() async {
    await _storage.write(key: _cleHostMtn, value: _hostMtnCtrl.text.trim());
    await _storage.write(key: _cleTplMtn, value: _tplMtnCtrl.text);
    await _storage.write(key: _cleHostOrange, value: _hostOrangeCtrl.text.trim());
    await _storage.write(key: _cleTplOrange, value: _tplOrangeCtrl.text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payloads MTN + Orange sauvegardés')));
      Navigator.pop(context);
    }
  }

  Widget _champ(String label, TextEditingController ctrl, {int lignes = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        maxLines: lignes,
        decoration: InputDecoration(border: const OutlineInputBorder(), labelText: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payloads'),
        bottom: TabBar(controller: _tab, tabs: const [
          Tab(text: 'MTN - Essai'),
          Tab(text: 'Orange - Forfait'),
        ]),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          // ONGLET MTN
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _champ('Host MTN (ex: yamo.mtn.cm:80)', _hostMtnCtrl),
              _champ('Template MTN', _tplMtnCtrl, lignes: 6),
              const Text('Utilisé quand : code = essai + SIM = MTN', style: TextStyle(fontSize: 12)),
            ]),
          ),
          // ONGLET ORANGE
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _champ('Host Orange', _hostOrangeCtrl),
              _champ('Template Orange', _tplOrangeCtrl, lignes: 6),
              const Text('Utilisé quand : code = forfait KC + SIM = Orange', style: TextStyle(fontSize: 12)),
            ]),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _sauvegarder,
        label: const Text('Sauvegarder'),
        icon: const Icon(Icons.save),
      ),
    );
  }
}
