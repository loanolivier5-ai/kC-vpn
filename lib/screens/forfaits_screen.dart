import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/forfait.dart';
import '../theme/app_theme.dart';
import '../config/app_config.dart';
import '../services/vpn_service.dart';
import '../services/client_api_service.dart';

class ForfaitsScreen extends StatefulWidget {
  final List<Forfait> forfaits;
  ForfaitsScreen({super.key, List<Forfait>? forfaits}) : forfaits = forfaits ?? forfaitsParDefaut;
  @override
  State<ForfaitsScreen> createState() => _ForfaitsScreenState();
}

class _ForfaitsScreenState extends State<ForfaitsScreen> {
  static const _storage = FlutterSecureStorage();
  final _codeAcheteCtrl = TextEditingController();
  final _clientApi = ClientApiService();
  bool _chargementEssai = false;
  bool _chargementCode = false;
  String? _monCode;
  String? _message;

  @override
  void initState() {
    super.initState();
    _chargerMonCode();
  }

  @override
  void dispose() {
    _codeAcheteCtrl.dispose();
    super.dispose();
  }

  Future<void> _chargerMonCode() async {
    final c = await _storage.read(key: 'kc_mon_code');
    if (mounted && c != null) setState(() => _monCode = c);
  }

  Future<String> _genererOuLireCode() async {
    var code = await _storage.read(key: 'kc_mon_code');
    if (code == null || code.isEmpty) {
      final r = Random();
      const lettres = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
      code = 'KC-' + List.generate(6, (_) => lettres[r.nextInt(lettres.length)]).join();
      await _storage.write(key: 'kc_mon_code', value: code);
      final pr = await SharedPreferences.getInstance();
      await pr.setString('kc_mon_code', code);
    }
    return code;
  }

  Future<void> _activerEssai() async {
    setState(() { _chargementEssai = true; _message = null; });
    try {
      final code = await _genererOuLireCode();
      final vpn = context.read<VpnService>();
      await vpn.definirIdentite(code);
      // Le tunnel utilise toujours le compte gratuit partage cote serveur,
      // mais le quota + l'identite sont ceux de KC-XXXXXX
      try { await _clientApi.loginParCode(code: AppConfig.codeGratuit); } catch (_) {}
      if (!mounted) return;
      setState(() { _monCode = code; _message = 'Essai active : 500 Mo aujourd hui. Ton code : $code'; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Essai active. Ton code : $code')));
    } catch (e) {
      if (mounted) setState(() => _message = 'Erreur essai : $e');
    } finally {
      if (mounted) setState(() => _chargementEssai = false);
    }
  }

  Future<void> _activerCodeAchete() async {
    final code = _codeAcheteCtrl.text.trim().toUpperCase();
    if (code.isEmpty) { setState(() => _message = 'Entre ton code achete recu sur WhatsApp'); return; }
    setState(() { _chargementCode = true; _message = null; });
    try {
      final compte = await _clientApi.loginParCode(code: code);
      await _storage.write(key: 'kc_code_activation', value: code);
      final vpn = context.read<VpnService>();
      await vpn.connecter(IdentifiantsSsh(host: compte.sshHost, port: compte.sshPort, username: compte.sshUsername, password: compte.sshPassword, payloadHost: compte.payloadHost, payloadTemplate: compte.payloadTemplate));
      if (!mounted) return;
      setState(() => _message = 'Forfait payant active sur ton compte ${_monCode ?? 'KC-XXXXXX'}.');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Forfait payant active.')));
    } catch (e) {
      if (mounted) setState(() => _message = 'Code invalide ou reseau indisponible. Verifie ton code.');
    } finally {
      if (mounted) setState(() => _chargementCode = false);
    }
  }

  Future<void> _ouvrirWhatsApp(BuildContext context, Forfait f) async {
    final message = Uri.encodeComponent('Bonjour, je veux souscrire au forfait ${f.nom} (${f.volumeGo == 0 ? "Illimite" : "${f.volumeGo.toStringAsFixed(0)} Go"} - ${f.dureeJours} jours - ${f.prixFcfa} F). Mon code KC : ${_monCode ?? 'pas encore cree, je vais activer l essai gratuit'}.');
    final uri = Uri.parse('https://wa.me/${AppConfig.whatsappNumero}?text=$message');
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Impossible d ouvrir WhatsApp. Numero : ${AppConfig.whatsappAffichage}')));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('WhatsApp non disponible. Numero : ${AppConfig.whatsappAffichage}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forfaits')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: widget.forfaits.length + 3,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) return const Text('1 - Choisis  -  2 - Paie sur WhatsApp  -  3 - Recois ton code', style: TextStyle(color: KCColors.textMuted, fontSize: 13));
          if (index == 1) return _carteEssai();
          if (index == 2) return _carteCodeAchete();
          return _carteForfait(context, widget.forfaits[index - 3]);
        },
      ),
    );
  }

  Widget _carteEssai() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('MTN - Essai gratuit', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: KCColors.green, borderRadius: BorderRadius.circular(20)), child: const Text('500 Mo / jour', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
          ]),
          const SizedBox(height: 8),
          const Text('Sans code, sans paiement. Le systeme te cree ton code KC-XXXXXX unique.', style: TextStyle(color: KCColors.textMuted, fontSize: 13)),
          if (_monCode != null) ...[const SizedBox(height: 8), Text('Ton code : $_monCode', style: const TextStyle(fontWeight: FontWeight.w700, color: KCColors.green))],
          if (_message != null) ...[const SizedBox(height: 8), Text(_message!, style: const TextStyle(fontSize: 13))],
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _chargementEssai ? null : _activerEssai, child: Text(_chargementEssai ? 'Activation...' : 'Activer l essai gratuit'))),
        ]),
      ),
    );
  }

  Widget _carteCodeAchete() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Tu as deja un code achete ?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          const Text('Colle-le ici, il active ton forfait payant sur ton meme compte KC-XXXXXX.', style: TextStyle(color: KCColors.textMuted, fontSize: 13)),
          const SizedBox(height: 12),
          TextField(controller: _codeAcheteCtrl, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Entrer le code achete', hintText: 'KC-XXXXXX ou code recu')),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _chargementCode ? null : _activerCodeAchete, child: Text(_chargementCode ? 'Activation...' : 'Activer mon forfait'))),
        ]),
      ),
    );
  }

  Widget _carteForfait(BuildContext context, Forfait f) {
    final prixTexte = f.prixFcfa == 0 ? 'Gratuit' : '${f.prixFcfa.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]} ')} F';
    final volumeTexte = f.volumeGo == 0 ? 'Illimite' : '${f.volumeGo.toStringAsFixed(0)} Go';
    final misEnAvant = f.badge == 'BEST SELLER';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _ouvrirWhatsApp(context, f),
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: misEnAvant ? KCColors.green : KCColors.stroke, width: misEnAvant ? 2 : 1)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.nom, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text('$volumeTexte - ${f.dureeJours} jours', style: const TextStyle(color: KCColors.textMuted)),
                if (f.badge != null) ...[const SizedBox(height: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(border: Border.all(color: KCColors.green), borderRadius: BorderRadius.circular(20)), child: Text(f.badge!, style: const TextStyle(fontSize: 11, color: KCColors.green, fontWeight: FontWeight.w700)))],
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(prixTexte, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: KCColors.green)),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: () => _ouvrirWhatsApp(context, f), child: const Text('Choisir')),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
