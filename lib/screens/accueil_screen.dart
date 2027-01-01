import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../services/vpn_service.dart';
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
  DateTime _gratuitExpire = DateTime.now().add(const Duration(days: 13));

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
      CompteSsh? compte = _compte;
      if (compte == null) { try { compte = await _clientApi.loginParCode(code: 'KC-GRATUIT'); } catch (_) {} }
      if (compte == null) { setState(() => _erreur = 'Compte gratuit MTN pas encore cree. Admin: creer code KC-GRATUIT (500 Mo/jour, 13 jours).'); return; }
      final pr = await SharedPreferences.getInstance();
      if (!_gratuitActif || _gratuitExpire.isBefore(DateTime.now())) { _gratuitExpire = DateTime.now().add(const Duration(days: 13)); await pr.setString('kc_gratuit_expire', _gratuitExpire.toIso8601String()); }
      await pr.setBool('kc_gratuit_actif', true);
      setState(() { _compte = compte; _gratuitActif = true; _codeConnu = true; });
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
      appBar: AppBar(title: const Text('KC-vpn')),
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
              _carteForfaitActif(context),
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

  Widget _carteForfaitGratuit(BuildContext context, VpnService vpn) {
    final consommeMo = vpn.totalMoDownAujourdhui + vpn.totalMoUpAujourdhui;
    final restantMo = (500 - consommeMo).clamp(0, 500).toDouble();
    final connecte = vpn.status == KCVpnStatus.connecte;
    final exp = '${_gratuitExpire.day.toString().padLeft(2,'0')}/${_gratuitExpire.month.toString().padLeft(2,'0')}/${_gratuitExpire.year}';
    return Card(color: Colors.orange.shade50, child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('MTN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(12)), child: Text(_gratuitActif ? 'FORFAIT - ACTIF' : 'GRATUIT', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)))]),
      const SizedBox(height: 4), const Text('500 MB  -  13 jours  -  SSH + Proxy  -  Sans achat'),
      const SizedBox(height: 8), const Text('Volume total: 500 MB / jour'),
      Text('Consomme aujourd\'hui: ${consommeMo.toStringAsFixed(1)} Mo'),
      Text('Restant: ${restantMo.toStringAsFixed(1)} Mo', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
      Text('Expiration: ~ $exp'),
      const SizedBox(height: 12), SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _chargementLogin ? null : () => _activerGratuit(vpn), child: Text(connecte ? 'DESACTIVER' : 'Activer les Go'))),
      if (_erreur != null) ...[const SizedBox(height: 8), Text(_erreur!, style: const TextStyle(color: Colors.red))],
      const SizedBox(height: 4), const Text('SIM MTN utilisable tous les jours, 500 Mo/jour, sans achat.', style: TextStyle(color: Colors.grey, fontSize: 12)),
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
            const Text('Reçu sur WhatsApp après ton paiement. Pas de mot de passe.'),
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
                final uri = Uri.parse('https://wa.me/237679682272?text=${Uri.encodeComponent('Bonjour, je veux commander un code KC-VPN')}');
                try {
                  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
                  if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('WhatsApp non disponible. Numero : +237 679682272')));
                } catch (_) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('WhatsApp non disponible. Numero : +237 679682272')));
                }
              },
              child: const Text('Commander un code sur WhatsApp +237 679682272'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carteStatutEtBouton(BuildContext context, VpnService vpn) {
    final connecte = vpn.status == KCVpnStatus.connecte;
    final enCours = vpn.status == KCVpnStatus.connexionEnCours || _chargementLogin;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(connecte ? 'Connecté' : (enCours ? 'Connexion...' : 'Déconnecté'), style: Theme.of(context).textTheme.headlineMedium),
            if (vpn.status == KCVpnStatus.erreur && vpn.dernierMessageErreur != null) ...[
              const SizedBox(height: 8),
              Text(vpn.dernierMessageErreur!, style: const TextStyle(color: KCColors.danger), textAlign: TextAlign.center),
            ],
            if (_erreur != null) ...[
              const SizedBox(height: 8),
              Text(_erreur!, style: const TextStyle(color: KCColors.danger), textAlign: TextAlign.center),
            ],
            const SizedBox(height: 20),
            GestureDetector(
              onTap: enCours ? null : () { if (connecte) { vpn.deconnecter(); } else { _connecterVpn(vpn); } },
              child: Container(
                width: 120, height: 120,
                decoration: BoxDecoration(shape: BoxShape.circle, color: connecte ? KCColors.green : Colors.grey.shade300),
                child: Icon(connecte ? Icons.power_settings_new : Icons.power_off, color: connecte ? Colors.white : Colors.grey.shade600, size: 48),
              ),
            ),
            const SizedBox(height: 12),
            Text(connecte ? 'DISCONNECT' : 'CONNECT', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _carteForfaitActif(BuildContext context) {
    final compte = _compte;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(compte?.username ?? '—', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text('${(compte?.trafficGo ?? 0).toStringAsFixed(1)} Go restants'),
              ],
            ),
            Text('${compte?.days ?? 0} j', style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
    );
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
                Text('↓ ${vpn.debitDownReel.toStringAsFixed(0)} Ko/s', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                Text('↑ ${vpn.debitUpReel.toStringAsFixed(0)} Ko/s', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
              ],
            ),
            const SizedBox(height: 4),
            Text(last60.isEmpty ? 'En attente de trafic - lance un telechargement / TikTok' : 'Temps reel - 60 dernieres secondes', style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 8),
            SizedBox(
              height: 90,
              width: double.infinity,
              child: CustomPaint(painter: _CourbePainter(last60)),
            ),
            const SizedBox(height: 4),
            const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('60s', style: TextStyle(color: Colors.grey, fontSize: 11)),
              Text('maintenant', style: TextStyle(color: Colors.grey, fontSize: 11)),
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
            Text('AUJOURD\'HUI : ${vpn.totalGoAujourdhui.toStringAsFixed(2)} Go', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text('↓ ${vpn.totalMoDownAujourdhui.toStringAsFixed(0)} Mo  ↑ ${vpn.totalMoUpAujourdhui.toStringAsFixed(0)} Mo'),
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
    final axe = Paint()..color = Colors.grey.withOpacity(0.3)..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), axe);
    if (points.length < 2) {
      final txt = TextPainter(text: const TextSpan(text: 'Pas encore de donnees', style: TextStyle(color: Colors.grey, fontSize: 12)), textDirection: TextDirection.ltr)..layout();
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
    trace(downs, Colors.green);
    trace(ups, Colors.blue);
  }
  @override
  bool shouldRepaint(covariant _CourbePainter old) => old.points.length != points.length;
}
