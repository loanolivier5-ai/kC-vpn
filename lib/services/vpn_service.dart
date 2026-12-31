import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';

enum KCVpnStatus { deconnecte, connexionEnCours, connecte, erreur }

class PointVitesse {
  final DateTime instant;
  final double koParSecondeDown;
  final double koParSecondeUp;
  PointVitesse(this.instant, this.koParSecondeDown, this.koParSecondeUp);
}

class IdentifiantsSsh {
  final String host;
  final int port;
  final String username;
  final String password;
  final String payloadHost;
  const IdentifiantsSsh({
    required this.host,
    required this.port,
    required this.username,
    required this.password,
    this.payloadHost = 'google.com:443',
  });
}

class VpnService extends ChangeNotifier {
  static const int portProxySocksLocal = 1080;

  SSHClient? _client;

  KCVpnStatus status = KCVpnStatus.deconnecte;
  String? dernierMessageErreur;

  int octetsDownAujourdhui = 0;
  int octetsUpAujourdhui = 0;

  double vitesseDownKoS = 0;
  double vitesseUpKoS = 0;
  double maxDownKoS = 0;
  double maxUpKoS = 0;

  final List<PointVitesse> historiqueSession = [];
  Timer? _timerCourbe;
  DateTime _jourCourant = DateTime.now();

  // --- Getters utilisés par partage_screen.dart + accueil_screen.dart ---
  bool get estConnecte => status == KCVpnStatus.connecte;
  int get portSocksReel => estConnecte ? portProxySocksLocal : 0;
  // HTTP proxy : pas encore implémenté côté natif -> 0 = "Port non disponible", jamais 8080 en dur
  int get portHttpReel => 0;

  // Débit réel : 0 si déconnecté, sinon valeur mesurée (pour l'instant 0 tant que le module natif n'est pas branché)
  double get debitDownReel => estConnecte ? vitesseDownKoS : 0;
  double get debitUpReel => estConnecte ? vitesseUpKoS : 0;

  // Appelée plus tard par le pont natif quand la vraie mesure sera dispo
  void mettreAJourCompteurs(int deltaDown, int deltaUp) {
    if (!estConnecte) return;
    octetsDownAujourdhui += deltaDown;
    octetsUpAujourdhui += deltaUp;
    notifyListeners();
  }

  void mettreAJourVitesse(double downKoS, double upKoS) {
    if (!estConnecte) {
      vitesseDownKoS = 0;
      vitesseUpKoS = 0;
      return;
    }
    vitesseDownKoS = downKoS;
    vitesseUpKoS = upKoS;
    if (downKoS > maxDownKoS) maxDownKoS = downKoS;
    if (upKoS > maxUpKoS) maxUpKoS = upKoS;
    notifyListeners();
  }

  Future<void> connecter(IdentifiantsSsh identifiants) async {
    if (status == KCVpnStatus.connexionEnCours) return;
    await _nettoyer();
    status = KCVpnStatus.connexionEnCours;
    dernierMessageErreur = null;
    notifyListeners();
    try {
      SSHSocket sshSocket;
      if (identifiants.payloadHost.isNotEmpty) {
        try {
          final connectPort = identifiants.payloadHost.isNotEmpty ? 80 : identifiants.port;
          final raw = await Socket.connect(identifiants.host, connectPort, timeout: const Duration(seconds: 10));
          raw.write('CONNECT ${identifiants.payloadHost} HTTP/1.1\r\nHost: ${identifiants.payloadHost}\r\nConnection: keep-alive\r\n\r\n');
          await raw.flush();
          final buf = StringBuffer();
          await for (final chunk in raw.timeout(const Duration(seconds: 10))) {
            buf.write(utf8.decode(chunk, allowMalformed: true));
            if (buf.toString().contains('\r\n\r\n')) break;
          }
          if (!buf.toString().contains('200')) throw Exception('CONNECT refuse: ${buf.toString().split('\r\n').first}');
          sshSocket = SSHSocket(raw);
        } catch (_) {
          sshSocket = await SSHSocket.connect(identifiants.host, identifiants.port);
        }
      } else {
        sshSocket = await SSHSocket.connect(identifiants.host, identifiants.port);
      }
      final socket = sshSocket;
      final client = SSHClient(
        socket,
        username: identifiants.username,
        onPasswordRequest: () => identifiants.password,
        handshakeTimeout: const Duration(seconds: 15),
        authTimeout: const Duration(seconds: 15),
      );
      await client.authenticated;
      await client.forwardDynamic(
        bindHost: '127.0.0.1',
        bindPort: portProxySocksLocal,
        options: const SSHDynamicForwardOptions(),
      );
      _client = client;
      status = KCVpnStatus.connecte;
      _demarrerCourbeTemps();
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
        historiqueSession.removeAt(0);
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
