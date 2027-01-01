import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
class PayloadScreen extends StatefulWidget {
  final String hostDefaut;
  const PayloadScreen({super.key, this.hostDefaut = 'yamo.mtn.cm:80'});
  @override State<PayloadScreen> createState() => _PayloadScreenState();
}
class _PayloadScreenState extends State<PayloadScreen> {
  static const _storage = FlutterSecureStorage();
  static const _cle = 'kc_payload_template';
  final _hostCtrl = TextEditingController();
  final _payloadCtrl = TextEditingController();
  String _method = 'CONNECT';
  @override void initState() {
    super.initState();
    _hostCtrl.text = widget.hostDefaut;
    _charger();
  }
  Future<void> _charger() async {
    final saved = await _storage.read(key: _cle);
    if (saved != null && saved.isNotEmpty) { _payloadCtrl.text = saved; }
    else { _payloadCtrl.text = 'CONNECT [host] HTTP/1.1[crlf]Host: [host][crlf]Connection: keep-alive[crlf][crlf]'; }
    setState((){});
  }
  void _generer() {
    final h = _hostCtrl.text.trim().isEmpty ? widget.hostDefaut : _hostCtrl.text.trim();
    if (_method == 'CONNECT') { _payloadCtrl.text = 'CONNECT [host] HTTP/1.1[crlf]Host: [host][crlf]Connection: keep-alive[crlf][crlf]'; }
    else if (_method == 'GET') { _payloadCtrl.text = 'GET http://[host]/ HTTP/1.1[crlf]Host: [host][crlf]Connection: keep-alive[crlf][crlf]'; }
    else { _payloadCtrl.text = 'POST http://[host]/ HTTP/1.1[crlf]Host: [host][crlf]Connection: keep-alive[crlf]Content-Length: 0[crlf][crlf]'; }
    setState((){});
  }
  Future<void> _sauver() async {
    await _storage.write(key: _cle, value: _payloadCtrl.text);
    if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payload sauvegarde'))); Navigator.pop(context); }
  }
  @override Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payload')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Host', style: TextStyle(fontWeight: FontWeight.bold)),
        TextField(controller: _hostCtrl, decoration: const InputDecoration(hintText: 'yamo.mtn.cm:80')),
        const SizedBox(height: 12),
        const Text('Methode', style: TextStyle(fontWeight: FontWeight.bold)),
        DropdownButton<String>(value: _method, isExpanded: true, items: const [DropdownMenuItem(value: 'CONNECT', child: Text('CONNECT')), DropdownMenuItem(value: 'GET', child: Text('GET')), DropdownMenuItem(value: 'POST', child: Text('POST'))], onChanged: (v){ if(v!=null){ setState(()=>_method=v); } }),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: _generer, child: const Text('Edit with payload generator')),
        const SizedBox(height: 16),
        const Text('Payload brut - tu peux editer [crlf] [host] [port] comme dans NPV', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(controller: _payloadCtrl, maxLines: 8, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'CONNECT [host] HTTP/1.1[crlf]...')),
        const SizedBox(height: 16),
        ElevatedButton(onPressed: _sauver, child: const Text('Enregistrer')),
        const SizedBox(height: 8),
        TextButton(onPressed: () async { await _storage.delete(key: _cle); _payloadCtrl.text = 'CONNECT [host] HTTP/1.1[crlf]Host: [host][crlf]Connection: keep-alive[crlf][crlf]'; setState((){}); }, child: const Text('Reinitialiser par defaut')),
      ]),
    );
  }
}
