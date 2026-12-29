import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../services/vpn_service.dart';

class AccueilScreen extends StatelessWidget {
  final String nomForfaitActif;
  final double goRestants;
  final int joursRestants;

  const AccueilScreen({
    super.key,
    required this.nomForfaitActif,
    required this.goRestants,
    required this.joursRestants,
  });

  @override
  Widget build(BuildContext context) {
    final vpn = context.watch<VpnService>();

    return Scaffold(
      appBar: AppBar(title: const Text('KC-vpn')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _carteStatutEtBouton(context, vpn),
            const SizedBox(height: 16),
            _carteForfaitActif(context),
            const SizedBox(height: 16),
            _carteCourbes(context, vpn),
            const SizedBox(height: 16),
            _carteTotalAujourdhui(context, vpn),
          ],
        ),
      ),
    );
  }

  Widget _carteStatutEtBouton(BuildContext context, VpnService vpn) {
    final connecte = vpn.status == KCVpnStatus.connecte;
    final enCours = vpn.status == KCVpnStatus.connexionEnCours;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              connecte ? 'Connecté' : (enCours ? 'Connexion...' : 'Déconnecté'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: enCours
                  ? null
                  : () {
                      if (connecte) {
                        vpn.deconnecter();
                      } else {
                        // Les clés/IP viennent du backend (wg-easy) associé
                        // au token de l'utilisateur ; voir AdminConfigService.
                        vpn.connecter(
                          clePriveePeer: 'À_RECUPERER_DEPUIS_LE_TOKEN',
                          ipPeer: '10.8.0.2',
                          clePubliqueServeur: 'À_RECUPERER_DEPUIS_LE_SERVEUR',
                        );
                      }
                    },
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: connecte ? KCColors.green : Colors.grey.shade300,
                ),
                child: Icon(
                  connecte ? Icons.power_settings_new : Icons.power_off,
                  color: connecte ? Colors.white : Colors.grey.shade600,
                  size: 48,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(connecte ? 'DISCONNECT' : 'CONNECT',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _carteForfaitActif(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nomForfaitActif, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text('${goRestants.toStringAsFixed(1)} Go restants'),
              ],
            ),
            Text('$joursRestants j', style: Theme.of(context).textTheme.titleLarge),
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
                Text('↓ ${connecte ? vpn.vitesseDownKoS.toStringAsFixed(0) : 0} Ko/s',
                    style: const TextStyle(
                        color: KCColors.cyanDownload, fontWeight: FontWeight.bold)),
                Text('↑ ${connecte ? vpn.vitesseUpKoS.toStringAsFixed(0) : 0} Ko/s',
                    style: const TextStyle(
                        color: KCColors.orangeUpload, fontWeight: FontWeight.bold)),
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
                    LineChartBarData(
                      spots: connecte && pointsDown.isNotEmpty
                          ? pointsDown
                          : [const FlSpot(0, 0), const FlSpot(1, 0)],
                      isCurved: true,
                      color: KCColors.cyanDownload,
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                    ),
                    LineChartBarData(
                      spots: connecte && pointsUp.isNotEmpty
                          ? pointsUp
                          : [const FlSpot(0, 0), const FlSpot(1, 0)],
                      isCurved: true,
                      color: KCColors.orangeUpload,
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Max session : ↓ ${vpn.maxDownKoS.toStringAsFixed(0)} Ko/s  '
              '↑ ${vpn.maxUpKoS.toStringAsFixed(0)} Ko/s',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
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
            Text('AUJOURD\'HUI : ${vpn.totalGoAujourdhui.toStringAsFixed(2)} Go',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              '↓ ${vpn.totalMoDownAujourdhui.toStringAsFixed(0)} Mo  '
              '↑ ${vpn.totalMoUpAujourdhui.toStringAsFixed(0)} Mo',
            ),
          ],
        ),
      ),
    );
  }
}
