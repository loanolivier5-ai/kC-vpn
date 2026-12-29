import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:wireguard_flutter_plus/wireguard_flutter_plus.dart';
import 'config_service.dart';

enum KCVpnStatus { deconnecte, connexionEnCours, connecte, erreur }

/// Point de mesure instantané pour les courbes fl_chart.
class PointVitesse {
  final DateTime instant;
  final double koParSecondeDown;
  final double koParSecondeUp;
  PointVitesse(this.instant, this.koParSecondeDown, this.koParSecondeUp);
}

/// Gère le tunnel WireGuard et expose, en temps réel, les vitesses
/// instantanées + le cumul du jour pour l'écran Accueil.
///
/// Utilise wireguard_flutter_plus, qui expose deux flux :
/// - vpnStageSnapshot : l'état de la connexion (connecting/connected/...)
/// - trafficSnapshot  : un Map avec downloadSpeed / uploadSpeed /
///   totalDownload / totalUpload, mis à jour en direct par le plugin.
///
/// La config WireGuard (clé privée du peer, IP interne, clé publique du
/// serveur) est générée côté backend (ex: wg-easy) au moment où un token
/// est créé pour l'utilisateur, puis transmise ici via [connecter].
class VpnService extends ChangeNotifier {
  static const _interfaceName = 'kc_vpn';
  final WireGuardFlutter _wireguard = WireGuardFlutter.instance;
  final ConfigService _configService = ConfigService();

  KCVpnStatus status = KCVpnStatus.deconnecte;

  // Compteurs cumulés depuis le début de la journée (remis à zéro à minuit).
  // Basés sur le "totalDownload/totalUpload" du plugin, qui repart de zéro
  // à chaque nouvelle connexion : on les additionne à une base journalière.
  int octetsDownAujourdhui = 0;
  int octetsUpAujourdhui = 0;
  int _baseDownSession = 0;
  int _baseUpSession = 0;

  // Vitesse instantanée et max de la session en cours.
  double vitesseDownKoS = 0;
  double vitesseUpKoS = 0;
  double maxDownKoS = 0;
  double maxUpKoS = 0;

  final List<PointVitesse> historiqueSession = [];

  StreamSubscription? _abonnementTrafic;
  StreamSubscription? _abonnementStage;
  DateTime _jourCourant = DateTime.now();

  /// Construit la config WireGuard (.conf) à partir des clés fournies par
  /// le backend (wg-easy) pour ce token/utilisateur.
  Future<String> _construireConfigWg({
    required String clePriveePeer,
    required String ipPeer,
    required String clePubliqueServeur,
  }) async {
    final host = await _configService.getHost();
    final port = await _configService.getPortWireguard();
    return '''
[Interface]
PrivateKey = $clePriveePeer
Address = $ipPeer/32
DNS = 1.1.1.1

[Peer]
PublicKey = $clePubliqueServeur
Endpoint = $host:$port
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25
''';
  }

  Future<void> connecter({
    required String clePriveePeer,
    required String ipPeer,
    required String clePubliqueServeur,
  }) async {
    status = KCVpnStatus.connexionEnCours;
    notifyListeners();
    try {
      final host = await _configService.getHost();
      final port = await _configService.getPortWireguard();
      final conf = await _construireConfigWg(
        clePriveePeer: clePriveePeer,
        ipPeer: ipPeer,
        clePubliqueServeur: clePubliqueServeur,
      );

      await _wireguard.initialize(
        interfaceName: _interfaceName,
        vpnName: 'KC-vpn',
      );

      _ecouterStageEtTrafic();

      await _wireguard.startVpn(
        serverAddress: '$host:$port',
        wgQuickConfig: conf,
        providerBundleIdentifier: 'com.kc.vpn',
      );
    } catch (e) {
      status = KCVpnStatus.erreur;
      notifyListeners();
    }
  }

  void _ecouterStageEtTrafic() {
    _abonnementStage?.cancel();
    _abonnementStage = _wireguard.vpnStageSnapshot.listen((stage) {
      final stageTexte = stage.toString().toLowerCase();
      if (stageTexte.contains('connected') && !stageTexte.contains('dis')) {
        status = KCVpnStatus.connecte;
        _baseDownSession = octetsDownAujourdhui;
        _baseUpSession = octetsUpAujourdhui;
      } else if (stageTexte.contains('denied') || stageTexte.contains('failed')) {
        status = KCVpnStatus.erreur;
      } else if (stageTexte.contains('disconnect')) {
        status = KCVpnStatus.deconnecte;
        vitesseDownKoS = 0;
        vitesseUpKoS = 0;
      } else {
        status = KCVpnStatus.connexionEnCours;
      }
      notifyListeners();
    });

    _abonnementTrafic?.cancel();
    _abonnementTrafic = _wireguard.trafficSnapshot.listen((data) {
      _traiterTrafic(data);
    });
  }

  /// [data] vient du plugin : downloadSpeed / uploadSpeed (octets/s),
  /// totalDownload / totalUpload (octets cumulés depuis le startVpn).
  void _traiterTrafic(Map<String, dynamic> data) {
    if (status != KCVpnStatus.connecte) return;

    final maintenant = DateTime.now();
    if (maintenant.day != _jourCourant.day) {
      octetsDownAujourdhui = 0;
      octetsUpAujourdhui = 0;
      _baseDownSession = 0;
      _baseUpSession = 0;
      _jourCourant = maintenant;
    }

    final downSpeed = (data['downloadSpeed'] as num?)?.toDouble() ?? 0;
    final upSpeed = (data['uploadSpeed'] as num?)?.toDouble() ?? 0;
    final totalDown = (data['totalDownload'] as num?)?.toInt() ?? 0;
    final totalUp = (data['totalUpload'] as num?)?.toInt() ?? 0;

    vitesseDownKoS = downSpeed / 1024;
    vitesseUpKoS = upSpeed / 1024;
    maxDownKoS = vitesseDownKoS > maxDownKoS ? vitesseDownKoS : maxDownKoS;
    maxUpKoS = vitesseUpKoS > maxUpKoS ? vitesseUpKoS : maxUpKoS;

    octetsDownAujourdhui = _baseDownSession + totalDown;
    octetsUpAujourdhui = _baseUpSession + totalUp;

    historiqueSession.add(PointVitesse(maintenant, vitesseDownKoS, vitesseUpKoS));
    if (historiqueSession.length > 120) {
      historiqueSession.removeAt(0); // garde les 2 dernières minutes
    }

    notifyListeners();
  }

  Future<void> deconnecter() async {
    await _wireguard.stopVpn();
    status = KCVpnStatus.deconnecte;
    vitesseDownKoS = 0;
    vitesseUpKoS = 0;
    await _abonnementTrafic?.cancel();
    await _abonnementStage?.cancel();
    notifyListeners();
  }

  double get totalGoAujourdhui =>
      (octetsDownAujourdhui + octetsUpAujourdhui) / (1024 * 1024 * 1024);

  double get totalMoDownAujourdhui => octetsDownAujourdhui / (1024 * 1024);
  double get totalMoUpAujourdhui => octetsUpAujourdhui / (1024 * 1024);

  @override
  void dispose() {
    _abonnementTrafic?.cancel();
    _abonnementStage?.cancel();
    super.dispose();
  }
}
