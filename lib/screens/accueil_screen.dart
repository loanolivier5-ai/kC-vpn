import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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

  @override
  void initState() {
    super.initState();
    _chargerCodeEnregistre();
  }

  Future<void> _chargerCodeEnregistre() async {
    final c = await _storage.read(key: _cleCode);
    if (c != null && c.isNotEmpty) {
      _codeCtrl.text = c;
      setState(() => _codeConnu = true);
    }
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
    return const Scaffold(body: Center(child: Text('TEST ACCUEIL OK')));
    final vpn = context.watch<VpnService>();
    return Scaffold(
      appBar: AppBar(title: const Text('KC-vpn')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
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
    final connecte = vpn.status == KCVpnStatus.connecte;
    final historique = vpn.historiqueSession;
    final pointsDown = <FlSpot>[];
    final pointsUp = <FlSpot>[];
    for (var i = 0; i < historique.length; i++) {
      pointsDown.add(FlSpot(i.toDouble(), historique[i].koParSecondeDown));
      pointsUp.add(FlSpot(i.toDouble(), historique[i].koParSecondeUp));
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('↓ ${connecte ? vpn.debitDownReel.toStringAsFixed(0) : 0} Ko/s', style: const TextStyle(color: KCColors.cyanDownload, fontWeight: FontWeight.bold)),
                Text('↑ ${connecte ? vpn.debitUpReel.toStringAsFixed(0) : 0} Ko/s', style: const TextStyle(color: KCColors.orangeUpload, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 140,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(spots: connecte && pointsDown.isNotEmpty ? pointsDown : [const FlSpot(0, 0), const FlSpot(1, 0)], isCurved: true, color: KCColors.cyanDownload, barWidth: 2, dotData: const FlDotData(show: false)),
                    LineChartBarData(spots: connecte && pointsUp.isNotEmpty ? pointsUp : [const FlSpot(0, 0), const FlSpot(1, 0)], isCurved: true, color: KCColors.orangeUpload, barWidth: 2, dotData: const FlDotData(show: false)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text('Max session : ↓ ${vpn.maxDownKoS.toStringAsFixed(0)} Ko/s  ↑ ${vpn.maxUpKoS.toStringAsFixed(0)} Ko/s', style: Theme.of(context).textTheme.bodyMedium),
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
