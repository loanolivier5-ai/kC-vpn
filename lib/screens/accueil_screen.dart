import 'dart:math';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../config/app_config.dart';
import '../models/forfait.dart';
import '../services/vpn_service.dart';
import '../services/vpn_native_bridge.dart';
import '../services/client_api_service.dart';

class AccueilScreen extends StatefulWidget {
  const AccueilScreen({super.key});
  @override
  State<AccueilScreen> createState() => _AccueilScreenState();
}

class _AccueilScreenState extends State<AccueilScreen> {
  static const _storage = FlutterSecureStorage();
  static const _cleCode = 'kc_code_activation';

  final _clientApi = ClientApiService();
  final _codeCtrl = TextEditingController();

  bool _codeConnu = false;
  bool _chargementLogin = false;
  String? _erreur;
  CompteSsh? _compte;
  bool _gratuitActif = false;
  DateTime _gratuitExpire = DateTime.now().add(const Duration(days: AppConfig.gratuitDureeJours));

  @override
  void initState() {
    super.initState();
    _chargerCodeEnregistre();
    _chargerGratuit();
  }

  Future<void> _chargerCodeEnregistre() async {
    final c = await _storage.read(key: _cleCode);
    if (c != null && c.isNotEmpty) {
      _codeCtrl.text = c;
      setState(() => _codeConnu = true);
    }
  }

  Future<void> _chargerGratuit() async {
    final pr = await SharedPreferences.getInstance();
    final exp = pr.getString('kc_gratuit_expire');
    if (!mounted) return;
    setState(() { _gratuitActif = pr.getBool('kc_gratuit_actif') ?? false; if (exp != null) _gratuitExpire = DateTime.tryParse(exp) ?? _gratuitExpire; if (_gratuitExpire.isBefore(DateTime.now())) _gratuitActif = false; });
  }
  Future<void> _activerGratuit(VpnService vpn) async {
    if (vpn.status == KCVpnStatus.connecte) { vpn.deconnecter(); return; }
    setState(() { _chargementLogin = true; _erreur = null; });
    try {
      var monCode = await _storage.read(key: 'kc_mon_code');
      if (monCode == null || monCode.isEmpty) {
        final r = Random();
        const lettres = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
        monCode = 'KC-' + List.generate(6, (_) => lettres[r.nextInt(lettres.length)]).join();
        await _storage.write(key: 'kc_mon_code', value: monCode);
        final pr0 = await SharedPreferences.getInstance();
        await pr0.setString('kc_mon_code', monCode);
      }
      await vpn.definirIdentite(monCode);

      CompteSsh? compte = _compte;
      if (compte == null) { try { compte = await _clientApi.loginParCode(code: AppConfig.codeGratuit); } catch (_) {} }
      if (compte == null) { setState(() => _erreur = 'Essai indisponible pour le moment. Admin: cree UNE FOIS le code ${AppConfig.codeGratuit} dans Admin > Clients, puis reessaie.'); return; }
      final pr = await SharedPreferences.getInstance();
      if (!_gratuitActif || _gratuitExpire.isBefore(DateTime.now())) { _gratuitExpire = DateTime.now().add(const Duration(days: AppConfig.gratuitDureeJours)); await pr.setString('kc_gratuit_expire', _gratuitExpire.toIso8601String()); }
      await pr.setBool('kc_gratuit_actif', true);
      final mc = await _storage.read(key: 'kc_mon_code'); if (mc != null) _codeCtrl.text = mc;
      setState(() { _compte = compte; _gratuitActif = true; _codeConnu = true; });
      try { await VpnNativeBridge().demanderExemptionBatterie(); } catch (_) {}
      await vpn.connecter(IdentifiantsSsh(host: compte.sshHost, port: compte.sshPort, username: compte.sshUsername, password: compte.sshPassword, payloadHost: compte.payloadHost, payloadTemplate: compte.payloadTemplate));
    } catch (e) { setState(() => _erreur = 'Erreur gratuit: $e'); }
    finally { if (mounted) setState(() => _chargementLogin = false); }
  }
  Future<void> _connecterVpn(VpnService vpn) async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _erreur = 'Entre ton code KC-XXXXXX reçu sur WhatsApp');
      return;
    }
    setState(() { _chargementLogin = true; _erreur = null; });
    try {
      final compte = await _clientApi.loginParCode(code: code);
      await _storage.write(key: _cleCode, value: code);
      setState(() { _compte = compte; _codeConnu = true; });
      try { await VpnNativeBridge().demanderExemptionBatterie(); } catch (_) {}
      await vpn.connecter(IdentifiantsSsh(
        host: compte.sshHost,
        port: compte.sshPort,
        username: compte.sshUsername,
        password: compte.sshPassword,
        payloadHost: compte.payloadHost,
        payloadTemplate: compte.payloadTemplate,
      ));
    } on ErreurClientApi catch (e) {
      setState(() => _erreur = e.message);
    } catch (e) {
      setState(() => _erreur = 'Erreur réseau, réessaie plus tard');
    } finally {
      setState(() => _chargementLogin = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vpn = context.watch<VpnService>();
    return Scaffold(
      appBar: AppBar(title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('KC-vpn\u26a1\U0001f511', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20)), Text('Rapidite, Securite et Fluidite', style: TextStyle(fontFamily: 'Georgia', fontStyle: FontStyle.italic, fontSize: 11, color: KCColors.textMuted))])),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _carteForfaitGratuit(context, vpn),
              const SizedBox(height: 16),
              if (!_codeConnu) _carteCode(context),
            if (_codeConnu) ...[
              _carteStatutEtBouton(context, vpn),
              const SizedBox(height: 16),
              _carteForfaitActif(context, vpn),
              const SizedBox(height: 16),
              _carteCourbes(context, vpn),
              const SizedBox(height: 16),
              _carteTotalAujourdhui(context, vpn),
            ],
          ],
        ),
      ),
    );
  }

  Widget _pill(String texte, {Color couleur = KCColors.green}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: couleur),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(texte, style: TextStyle(color: couleur, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  Widget _carteForfaitGratuit(BuildContext context, VpnService vpn) {
    final consommeMo = vpn.totalMoDownAujourdhui + vpn.totalMoUpAujourdhui;
    final restantMo = (AppConfig.gratuitQuotaMoParJour - consommeMo).clamp(0, AppConfig.gratuitQuotaMoParJour).toDouble();
    final connecte = vpn.status == KCVpnStatus.connecte;
    final exp = '${_gratuitExpire.day.toString().padLeft(2,'0')}/${_gratuitExpire.month.toString().padLeft(2,'0')}/${_gratuitExpire.year}';
    return Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('MTN · Essai gratuit', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: KCColors.navyText)),
        _pill(_gratuitActif ? '● Connecté' : 'Disponible'),
      ]),
      const SizedBox(height: 10),
      Text('Restant aujourd\'hui', style: TextStyle(color: KCColors.textMuted, fontSize: 12)),
      Text('${restantMo.toStringAsFixed(0)} Mo', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 26, color: KCColors.navyText)),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(
          value: (restantMo / AppConfig.gratuitQuotaMoParJour).clamp(0, 1),
          minHeight: 6,
          backgroundColor: KCColors.stroke,
          valueColor: const AlwaysStoppedAnimation(KCColors.green),
        ),
      ),
      const SizedBox(height: 10),
      Text('Expiration ~ $exp', style: TextStyle(color: KCColors.textMuted, fontSize: 12)),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _chargementLogin ? null : () => _activerGratuit(vpn), child: Text(connecte ? 'Désactiver' : 'Activer les Go'))),
      if (_erreur != null) ...[const SizedBox(height: 8), Text(_erreur!, style: const TextStyle(color: KCColors.danger))],
    ])));
  }
  Widget _carteCode(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Entre ton code d\'activation', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('Reçu sur WhatsApp après ton paiement. Pas de mot de passe.', style: TextStyle(color: KCColors.textMuted)),
            const SizedBox(height: 12),
            TextField(
              controller: _codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Code KC-XXXXXX', hintText: 'KC-XXXXXX'),
            ),
            const SizedBox(height: 16),
            if (_erreur != null) ...[
              Text(_erreur!, style: const TextStyle(color: KCColors.danger)),
              const SizedBox(height: 8),
            ],
            ElevatedButton(
              onPressed: _chargementLogin ? null : () => _connecterVpn(context.read<VpnService>()),
              child: _chargementLogin
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Activer et se connecter'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () async {
                final uri = Uri.parse(AppConfig.whatsappUrl);
                try {
                  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
                  if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('WhatsApp non disponible. Numero : ${AppConfig.whatsappAffichage}')));
                } catch (_) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('WhatsApp non disponible. Numero : ${AppConfig.whatsappAffichage}')));
                }
              },
              child: Text('Commander un code sur WhatsApp ${AppConfig.whatsappAffichage}'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carteStatutEtBouton(BuildContext context, VpnService vpn) {
    final connecte = vpn.status == KCVpnStatus.connecte;
    final enCours = vpn.status == KCVpnStatus.connexionEnCours || _chargementLogin;
    final compte = _compte;
    final totalGo = compte?.trafficGo ?? 0;
    final consommeGo = (vpn.totalGoCumule).clamp(0, totalGo > 0 ? totalGo : 1);
    final restantGo = (totalGo - consommeGo).clamp(0, totalGo > 0 ? totalGo : 0);
    final part = totalGo > 0 ? (restantGo / totalGo).clamp(0.0, 1.0) : 1.0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Column(
          children: [
            if (vpn.status == KCVpnStatus.erreur && vpn.dernierMessageErreur != null) ...[
              Text(vpn.dernierMessageErreur!, style: const TextStyle(color: KCColors.danger), textAlign: TextAlign.center),
              const SizedBox(height: 8),
            ],
            if (_erreur != null) ...[
              Text(_erreur!, style: const TextStyle(color: KCColors.danger), textAlign: TextAlign.center),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: 220, height: 220,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: enCours ? null : part,
                    strokeWidth: 9,
                    backgroundColor: KCColors.stroke,
                    valueColor: const AlwaysStoppedAnimation(KCColors.green),
                  ),
                ),
                GestureDetector(
                  onTap: enCours ? null : () { if (connecte) { vpn.deconnecter(); } else { _connecterVpn(vpn); } },
                  child: Container(
                    width: 160, height: 160,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: KCColors.card,
                      border: Border.all(color: KCColors.stroke),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(connecte ? Icons.power_settings_new : Icons.power_off,
                          color: connecte ? KCColors.green : KCColors.textMuted, size: 36),
                      const SizedBox(height: 6),
                      Text(
                        connecte ? 'Connecté' : (enCours ? 'Connexion…' : 'Déconnecté'),
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: connecte ? KCColors.green : KCColors.navyText),
                      ),
                    ]),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            Text(
              connecte ? 'Touche le cercle pour te déconnecter' : 'Touche le cercle pour te connecter',
              style: const TextStyle(color: KCColors.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carteForfaitActif(BuildContext context, VpnService vpn) {
    final f = forfaitsParDefaut.firstWhere((e) => e.badge == 'BEST SELLER', orElse: () => forfaitsParDefaut.first);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _choisirBestSeller(f),
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: KCColors.green, width: 2)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.nom, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                const Text('5 Go - 3 jours', style: TextStyle(color: KCColors.textMuted)),
                const SizedBox(height: 8),
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(border: Border.all(color: KCColors.green), borderRadius: BorderRadius.circular(20)), child: const Text('BEST SELLER', style: TextStyle(fontSize: 11, color: KCColors.green, fontWeight: FontWeight.w700))),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                const Text('500 F', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: KCColors.green)),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: () => _choisirBestSeller(f), child: const Text('Choisir')),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Future<void> _choisirBestSeller(Forfait f) async {
    final monCode = await _storage.read(key: 'kc_mon_code') ?? '';
    final msg = Uri.encodeComponent('Bonjour KC-vpn, je veux commander le forfait ${f.nom} - 5 Go - 3 jours - 500 F. Mon code : $monCode');
    final uri = Uri.parse('https://wa.me/${AppConfig.whatsappNumero}?text=$msg');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('WhatsApp non disponible. Numero : ${AppConfig.whatsappAffichage}')));
  }

Widget _carteCourbes(BuildContext context, VpnService vpn) {
    final hist = vpn.historiqueSession;
    final last60 = hist.length > 60 ? hist.sublist(hist.length - 60) : hist;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('↓ ${vpn.debitDownReel.toStringAsFixed(0)} Ko/s', style: const TextStyle(fontWeight: FontWeight.w700, color: KCColors.green)),
                Text('↑ ${vpn.debitUpReel.toStringAsFixed(0)} Ko/s', style: const TextStyle(fontWeight: FontWeight.w700, color: KCColors.cyanDownload)),
              ],
            ),
            const SizedBox(height: 4),
            Text(last60.isEmpty ? 'En attente de trafic — lance un téléchargement' : 'Temps réel — 60 dernières secondes', style: const TextStyle(color: KCColors.textMuted, fontSize: 12)),
            const SizedBox(height: 8),
            SizedBox(
              height: 90,
              width: double.infinity,
              child: CustomPaint(painter: _CourbePainter(last60)),
            ),
            const SizedBox(height: 4),
            const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('60s', style: TextStyle(color: KCColors.textMuted, fontSize: 11)),
              Text('maintenant', style: TextStyle(color: KCColors.textMuted, fontSize: 11)),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _carteTotalAujourdhui(BuildContext context, VpnService vpn) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Aujourd\'hui', style: TextStyle(color: KCColors.textMuted, fontSize: 12)),
            Text('${vpn.totalGoAujourdhui.toStringAsFixed(2)} Go', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: KCColors.navyText)),
            const SizedBox(height: 6),
            Text('↓ ${vpn.totalMoDownAujourdhui.toStringAsFixed(0)} Mo  ↑ ${vpn.totalMoUpAujourdhui.toStringAsFixed(0)} Mo', style: const TextStyle(color: KCColors.textMuted)),
          ],
        ),
      ),
    );
  }

}

class _CourbePainter extends CustomPainter {
  final List<dynamic> points;
  _CourbePainter(this.points);
  double _down(dynamic p) {
    try { final v = (p as dynamic).koParSecondeDown; if (v is num) return v.toDouble(); } catch (_) {}
    return 0;
  }
  double _up(dynamic p) {
    try { final v = (p as dynamic).koParSecondeUp; if (v is num) return v.toDouble(); } catch (_) {}
    return 0;
  }
  @override
  void paint(Canvas canvas, Size size) {
    final axe = Paint()..color = KCColors.stroke..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), axe);
    if (points.length < 2) {
      final txt = TextPainter(text: const TextSpan(text: 'Pas encore de données', style: TextStyle(color: KCColors.textMuted, fontSize: 12)), textDirection: TextDirection.ltr)..layout();
      txt.paint(canvas, Offset(size.width / 2 - 60, size.height / 2 - 8));
      return;
    }
    final downs = points.map(_down).toList();
    final ups = points.map(_up).toList();
    final maxV = [...downs, ...ups].fold<double>(1, (a, b) => b > a ? b : a);
    void trace(List<double> vals, Color c) {
      final path = Path();
      for (var i = 0; i < vals.length; i++) {
        final x = size.width * i / (vals.length - 1);
        final y = size.height - (vals[i] / maxV) * (size.height - 6);
        if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
      }
      canvas.drawPath(path, Paint()..color = c..strokeWidth = 2..style = PaintingStyle.stroke);
    }
    trace(downs, KCColors.green);
    trace(ups, KCColors.cyanDownload);
  }
  @override
  bool shouldRepaint(covariant _CourbePainter old) => old.points.length != points.length;
}
