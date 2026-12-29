import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:wireguard_flutter/wireguard_flutter.dart';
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
/// La config WireGuard (clé privée du peer, IP interne, clé publique du
/// serveur) est générée côté backend (ex: wg-easy) au moment où un token
/// est créé pour l'utilisateur, puis transmise ici via [chargerConfigPeer].
class VpnService extends ChangeNotifier {
  static const _interfaceName = 'kc_vpn';
  final WireGuardFlutter _wireguard = WireGuardFlutter.instance;
  final ConfigService _configService = ConfigService();

  KCVpnStatus status = KCVpnStatus.deconnecte;

  // Compteurs cumulés depuis le début de la journée (remis à zéro à minuit).
  int octetsDownAujourdhui = 0;
  int octetsUpAujourdhui = 0;

  // Vitesse instantanée et max de la session en cours.
  double vitesseDownKoS = 0;
  double vitesseUpKoS = 0;
  double maxDownKoS = 0;
  double maxUpKoS = 0;

  final List<PointVitesse> historiqueSession = [];

  Timer? _timerMesure;
  int _dernierTotalDown = 0;
  int _dernierTotalUp = 0;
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
      final conf = await _construireConfigWg(
        clePriveePeer: clePriveePeer,
        ipPeer: ipPeer,
        clePubliqueServeur: clePubliqueServeur,
      );
      await _wireguard.initialize(interfaceName: _interfaceName);
      await _wireguard.startVpn(
        serverAddress: '', // dérivé de la config ci-dessous
        wgQuickConfig: conf,
        providerBundleIdentifier: 'com.kc.vpn',
      );
      status = KCVpnStatus.connecte;
      _demarrerMesurePeriodique();
    } catch (e) {
      status = KCVpnStatus.erreur;
    }
    notifyListeners();
  }

  Future<void> deconnecter() async {
    await _wireguard.stopVpn();
    status = KCVpnStatus.deconnecte;
    vitesseDownKoS = 0;
    vitesseUpKoS = 0;
    _timerMesure?.cancel();
    notifyListeners();
  }

  void _demarrerMesurePeriodique() {
    _timerMesure?.cancel();
    _timerMesure = Timer.periodic(const Duration(seconds: 1), (_) async {
      await _mettreAJourMesures();
    });
  }

  /// Lit les octets transférés depuis l'interface WireGuard et calcule
  /// la vitesse instantanée (Ko/s), en gérant le changement de jour.
  Future<void> _mettreAJourMesures() async {
    if (status != KCVpnStatus.connecte) return;

    final maintenant = DateTime.now();
    if (maintenant.day != _jourCourant.day) {
      octetsDownAujourdhui = 0;
      octetsUpAujourdhui = 0;
      _jourCourant = maintenant;
    }

    final stats = await _wireguard.getStats();
    final totalDown = stats?.rxBytes ?? _dernierTotalDown;
    final totalUp = stats?.txBytes ?? _dernierTotalUp;

    final deltaDown = (totalDown - _dernierTotalDown).clamp(0, 1 << 32);
    final deltaUp = (totalUp - _dernierTotalUp).clamp(0, 1 << 32);

    vitesseDownKoS = deltaDown / 1024;
    vitesseUpKoS = deltaUp / 1024;
    maxDownKoS = vitesseDownKoS > maxDownKoS ? vitesseDownKoS : maxDownKoS;
    maxUpKoS = vitesseUpKoS > maxUpKoS ? vitesseUpKoS : maxUpKoS;

    octetsDownAujourdhui += deltaDown;
    octetsUpAujourdhui += deltaUp;

    _dernierTotalDown = totalDown;
    _dernierTotalUp = totalUp;

    historiqueSession.add(PointVitesse(maintenant, vitesseDownKoS, vitesseUpKoS));
    if (historiqueSession.length > 120) {
      historiqueSession.removeAt(0); // garde les 2 dernières minutes
    }

    notifyListeners();
  }

  double get totalGoAujourdhui =>
      (octetsDownAujourdhui + octetsUpAujourdhui) / (1024 * 1024 * 1024);

  double get totalMoDownAujourdhui => octetsDownAujourdhui / (1024 * 1024);
  double get totalMoUpAujourdhui => octetsUpAujourdhui / (1024 * 1024);

  @override
  void dispose() {
    _timerMesure?.cancel();
    super.dispose();
  }
}
