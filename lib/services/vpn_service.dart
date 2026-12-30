import 'dart:async';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';

enum KCVpnStatus { deconnecte, connexionEnCours, connecte, erreur }

/// Point de mesure instantané pour les courbes fl_chart.
class PointVitesse {
  final DateTime instant;
  final double koParSecondeDown;
  final double koParSecondeUp;
  PointVitesse(this.instant, this.koParSecondeDown, this.koParSecondeUp);
}

/// Identifiants SSH reçus de l'API client ShaHaN (?act=login) pour
/// l'utilisateur connecté.
class IdentifiantsSsh {
  final String host;
  final int port;
  final String username;
  final String password;
  const IdentifiantsSsh({
    required this.host,
    required this.port,
    required this.username,
    required this.password,
  });
}

/// Gère le tunnel SSH (panel ShaHaN : comptes SSH Linux — pas WireGuard,
/// pas Xray/VLESS/Trojan) et expose l'état de connexion pour l'écran
/// Accueil.
///
/// Fonctionnement réel :
/// - Connexion SSH authentifiée avec les identifiants du compte ShaHaN
///   (dartssh2, librairie SSH pure Dart, vérifiée sur pub.dev).
/// - Ouverture d'un proxy SOCKS5 local (127.0.0.1:1080) à travers le
///   tunnel SSH, via `forwardDynamic` (équivalent de `ssh -D 1080`) :
///   c'est la fonctionnalité "SSH -D" officielle du plugin, qui gère
///   elle-même tout le protocole SOCKS5 et le relais vers le serveur SSH.
///
/// LIMITES CONNUES (volontairement non masquées) :
/// 1. Ceci ouvre un proxy SOCKS5 local, pas un VPN système Android. Pour
///    que TOUT le trafic du téléphone (toutes les apps) passe par ce
///    tunnel automatiquement, il faut en plus un module natif Android
///    (VpnService + pont vers ce proxy, type tun2socks). Ce module n'est
///    pas inclus ici : c'est un développement natif séparé.
/// 2. `forwardDynamic` ne fournit pas d'API publique documentée pour
///    compter les octets qui transitent par chaque connexion SOCKS5.
///    Plutôt que d'inventer un chiffre (comme l'ancien code le faisait
///    avec une méthode `getStats()` qui n'existait pas), les compteurs
///    de trafic restent à 0 ici. La vraie mesure demandera soit une
///    remontée côté serveur (ex: lire les compteurs réseau du VPS pour
///    cet utilisateur), soit le module natif Android mentionné au-dessus
///    une fois qu'il captera lui-même les paquets.
class VpnService extends ChangeNotifier {
  static const int portProxySocksLocal = 1080;

  SSHClient? _client;

  KCVpnStatus status = KCVpnStatus.deconnecte;
  String? dernierMessageErreur;

  // Compteurs cumulés depuis le début de la journée (remis à zéro à
  // minuit). Voir limite n°2 ci-dessus : à 0 tant que la mesure réelle
  // n'est pas branchée.
  int octetsDownAujourdhui = 0;
  int octetsUpAujourdhui = 0;

  double vitesseDownKoS = 0;
  double vitesseUpKoS = 0;
  double maxDownKoS = 0;
  double maxUpKoS = 0;

  final List<PointVitesse> historiqueSession = [];

  Timer? _timerCourbe;
  DateTime _jourCourant = DateTime.now();

  Future<void> connecter(IdentifiantsSsh identifiants) async {
    status = KCVpnStatus.connexionEnCours;
    dernierMessageErreur = null;
    notifyListeners();

    try {
      final socket = await SSHSocket.connect(identifiants.host, identifiants.port);

      final client = SSHClient(
        socket,
        username: identifiants.username,
        onPasswordRequest: () => identifiants.password,
        handshakeTimeout: const Duration(seconds: 15),
        authTimeout: const Duration(seconds: 15),
      );

      // Lève une erreur si l'authentification SSH échoue.
      await client.authenticated;

      // Ouvre le proxy SOCKS5 local à travers le tunnel (ssh -D 1080).
      await client.forwardDynamic(
        bindHost: '127.0.0.1',
        bindPort: portProxySocksLocal,
        options: const SSHDynamicForwardOptions(),
      );

      _client = client;
      status = KCVpnStatus.connecte;
      _demarrerCourbeTemps();

      // Détecte une coupure côté serveur / réseau.
      client.done.then((_) {
        if (status == KCVpnStatus.connecte) {
          status = KCVpnStatus.deconnecte;
          vitesseDownKoS = 0;
          vitesseUpKoS = 0;
          _timerCourbe?.cancel();
          notifyListeners();
        }
      });
    } catch (e) {
      status = KCVpnStatus.erreur;
      dernierMessageErreur = 'Connexion SSH impossible : $e';
      await _nettoyer();
    }
    notifyListeners();
  }

  void _demarrerCourbeTemps() {
    _timerCourbe?.cancel();
    _timerCourbe = Timer.periodic(const Duration(seconds: 1), (_) {
      if (status != KCVpnStatus.connecte) return;

      final maintenant = DateTime.now();
      if (maintenant.day != _jourCourant.day) {
        octetsDownAujourdhui = 0;
        octetsUpAujourdhui = 0;
        _jourCourant = maintenant;
      }

      historiqueSession.add(PointVitesse(maintenant, vitesseDownKoS, vitesseUpKoS));
      if (historiqueSession.length > 120) {
        historiqueSession.removeAt(0); // garde les 2 dernières minutes
      }
      notifyListeners();
    });
  }

  Future<void> deconnecter() async {
    await _nettoyer();
    status = KCVpnStatus.deconnecte;
    vitesseDownKoS = 0;
    vitesseUpKoS = 0;
    notifyListeners();
  }

  Future<void> _nettoyer() async {
    _timerCourbe?.cancel();
    _client?.close();
    _client = null;
  }

  double get totalGoAujourdhui =>
      (octetsDownAujourdhui + octetsUpAujourdhui) / (1024 * 1024 * 1024);

  double get totalMoDownAujourdhui => octetsDownAujourdhui / (1024 * 1024);
  double get totalMoUpAujourdhui => octetsUpAujourdhui / (1024 * 1024);

  @override
  void dispose() {
    _nettoyer();
    super.dispose();
  }
}
