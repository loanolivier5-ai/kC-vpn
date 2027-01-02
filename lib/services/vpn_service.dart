import 'vpn_native_bridge.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'log_service.dart';
import 'payload_selector.dart';
import 'client_api_service.dart';
import '../config/app_config.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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
  final String payloadTemplate;
  const IdentifiantsSsh({
    required this.host,
    required this.port,
    required this.username,
    required this.password,
    this.payloadHost = '',
    this.payloadTemplate = '',
  });

  // Decision UNIQUEMENT sur le type de code (essai KC-GRATUIT vs tout autre code = payant),
  // jamais sur un choix utilisateur. Code inconnu/vide -> essai (MTN) par defaut, pour ne
  // jamais bloquer un nouvel utilisateur sans data. L'auth (username/password) ne change pas
  // de nature : mot de passe dans les 2 cas, mot de passe TOUJOURS celui renvoye par l'API
  // (compte.sshPassword), jamais fixe en dur.
  factory IdentifiantsSsh.pourCode({required String code, required CompteSsh compte}) {
    final codeNettoye = code.trim().toUpperCase();
    final estPayant = codeNettoye.isNotEmpty && codeNettoye != AppConfig.codeGratuit;
    if (!estPayant) {
      // Essai (ou code vide/inconnu) -> config MTN deja renvoyee par l'API, inchangee depuis avant 792840b.
      return IdentifiantsSsh(
        host: compte.sshHost,
        port: compte.sshPort,
        username: compte.sshUsername,
        password: compte.sshPassword,
        payloadHost: compte.payloadHost,
        payloadTemplate: compte.payloadTemplate,
      );
    }
    // Payant -> config Orange fixe, testee reelle sur NPV Tunnel (fournie par l'utilisateur).
    // Seul le mot de passe vient de l'API ; host/port/username/payload sont ceux valides sur le terrain.
    return IdentifiantsSsh(
      host: '77.216.224.147',
      port: 80,
      username: 'kcuser',
      password: compte.sshPassword,
      payloadHost: '77.216.224.147:80',
      payloadTemplate: 'GET / HTTP/1.1[crlf]FoxNews.com;www.epicgames.com;us.shop.battle.net;unity3d.com;www.icloud.com;www.bing.com;www.samsung.com;store.nintendo.com.br;www.garena.com;n41-06-05.opera-mini.net[crlf]Host: m.batch.com[crlf][crlf]',
    );
  }
}

class VpnService extends ChangeNotifier {
  int portProxySocksLocal = 1082;

  SSHClient? _client;
  ServerSocket? _tunnelServer;

  KCVpnStatus status = KCVpnStatus.deconnecte;
  String? dernierMessageErreur;

  int octetsDownAujourdhui = 0;
  int octetsUpAujourdhui = 0;
  int octetsDownCumule = 0;
  int octetsUpCumule = 0;
  String _userCumul = 'defaut';
  String _dateCumul = '';

  double vitesseDownKoS = 0;
  double vitesseUpKoS = 0;
  double maxDownKoS = 0;
  double maxUpKoS = 0;

  final List<PointVitesse> historiqueSession = [];
  Timer? _timerCourbe;
  Timer? _watchdogTimer;
  List<int>? _statsPrecedentesWatchdog;
  int _statsFigees = 0;
  int _tentativesReconnect = 0;
  bool _reconnexionEnCours = false;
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
  Future<void> _chargerCumul() async { try { final pr = await SharedPreferences.getInstance(); final auj = DateTime.now().toIso8601String().substring(0,10); final dateSauvee = pr.getString('kc_cumul_date_$_userCumul') ?? ''; if (dateSauvee == auj) { octetsDownAujourdhui = pr.getInt('kc_cumul_down_auj_$_userCumul') ?? 0; octetsUpAujourdhui = pr.getInt('kc_cumul_up_auj_$_userCumul') ?? 0; } else { octetsDownAujourdhui = 0; octetsUpAujourdhui = 0; } octetsDownCumule = pr.getInt('kc_cumul_down_$_userCumul') ?? 0; octetsUpCumule = pr.getInt('kc_cumul_up_$_userCumul') ?? 0; _dateCumul = auj; } catch (_) {} }
  Future<void> definirIdentite(String code) async { _userCumul = code; await _chargerCumul(); }
  Future<void> _sauverCumul() async { try { final pr = await SharedPreferences.getInstance(); final auj = DateTime.now().toIso8601String().substring(0,10); await pr.setString('kc_cumul_date_$_userCumul', auj); await pr.setInt('kc_cumul_down_auj_$_userCumul', octetsDownAujourdhui); await pr.setInt('kc_cumul_up_auj_$_userCumul', octetsUpAujourdhui); await pr.setInt('kc_cumul_down_$_userCumul', octetsDownCumule); await pr.setInt('kc_cumul_up_$_userCumul', octetsUpCumule); } catch (_) {} }
  void mettreAJourCompteurs(int deltaDown, int deltaUp) {
    if (!estConnecte) return;
    octetsDownAujourdhui += deltaDown; octetsDownCumule += deltaDown;
    octetsUpAujourdhui += deltaUp; octetsUpCumule += deltaUp; _sauverCumul();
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

  
  // Ping caché style NPV : ouvre la route MTN sans data, sans UI
  Future<void> _pingCache(IdentifiantsSsh identifiants) async {
    try {
      if (identifiants.payloadHost.isEmpty) return;
      final crlf = String.fromCharCodes([13, 10]);
      var tpl = identifiants.payloadTemplate.trim();
      if (tpl.isEmpty) {
        tpl = 'GET / HTTP/1.1[crlf]Host: [host][crlf][crlf]CONNECT [host_port] HTTP/1.1[crlf]Host: [host][crlf]Connection: Keep-Alive[crlf][crlf]';
      }
      final payload = tpl
          .replaceAll('[host_port]', '${identifiants.host}:${identifiants.port}')
          .replaceAll('[host]', identifiants.payloadHost)
          .replaceAll('[crlf]', crlf)
          .replaceAll('[lf]', String.fromCharCodes([10]));
      final proxyHost = identifiants.payloadHost.split(':').first;
      final proxyPort = identifiants.payloadHost.contains(':')
          ? int.tryParse(identifiants.payloadHost.split(':').last) ?? 80
          : 80;
      final s = await Socket.connect(proxyHost, proxyPort, timeout: const Duration(seconds: 5));
      await Future.delayed(const Duration(milliseconds: 300));
      s.destroy();
    } catch (_) {
      // Silence : même si le ping échoue, on continue vers CONNECT
    }
  }

  IdentifiantsSsh? _dernierIdentifiants;
  List<int>? _derniereStats;

  Future<void> connecter(IdentifiantsSsh identifiants, {String sim = '', String typeCode = ''}) async {
    // Hosts modifiables depuis PayloadScreen
    if (sim.isNotEmpty && typeCode.isNotEmpty) {
      const storage = FlutterSecureStorage();
      final hostMtn = await storage.read(key: 'kc_payload_host_mtn') ?? '';
      final hostOrange = await storage.read(key: 'kc_payload_host_orange') ?? '';
      final tplMtn = await storage.read(key: 'kc_payload_template_mtn') ?? '';
      final tplOrange = await storage.read(key: 'kc_payload_template_orange') ?? '';
      final choix = PayloadSelector.choisir(
        sim: sim,
        typeCode: typeCode,
        payloadHostMtn: hostMtn,
        payloadTemplateMtn: tplMtn,
        payloadHostOrange: hostOrange,
        payloadTemplateOrange: tplOrange,
      );
      identifiants = IdentifiantsSsh(
        host: identifiants.host,
        port: identifiants.port,
        username: identifiants.username,
        password: identifiants.password,
        payloadHost: choix.payloadHost,
        payloadTemplate: choix.payloadTemplate,
      );
    }
    _userCumul = identifiants.username;
    await _chargerCumul();
    _dernierIdentifiants = identifiants;
    if (status == KCVpnStatus.connexionEnCours) return;
    await _nettoyer();
    status = KCVpnStatus.connexionEnCours;
    LogService.instance.add('Connexion...');
    await _pingCache(identifiants); // Ping NPV caché, invisible, réveille MTN
    dernierMessageErreur = null;
    notifyListeners();
    try {
      SSHSocket sshSocket;
      if (identifiants.payloadHost.isNotEmpty) {
        try {
          final crlf = String.fromCharCodes([13, 10]);
          final proxyHost = identifiants.payloadHost.split(':').first;
          final proxyPort = identifiants.payloadHost.contains(':') ? int.tryParse(identifiants.payloadHost.split(':').last) ?? 80 : 80;
          final raw = await Socket.connect(proxyHost, proxyPort, timeout: const Duration(seconds: 10));
                      try { raw.setOption(SocketOption.tcpNoDelay, true); } catch (_) {}
          LogService.instance.add('Proxy -> connecté');
          var tplPre = identifiants.payloadTemplate.trim();
          if (tplPre.isEmpty) { tplPre = 'GET / HTTP/1.1[crlf]Host: [host][crlf][crlf]CONNECT [host_port] HTTP/1.1[crlf]Host: [host][crlf]Connection: Keep-Alive[crlf][crlf]'; }
          final sshHostPortPre = '${identifiants.host}:${identifiants.port}';
          var payload = tplPre.replaceAll('[host_port]', sshHostPortPre).replaceAll('[ssh_host]', identifiants.host).replaceAll('[ssh_port]', identifiants.port.toString()).replaceAll('[host]', identifiants.payloadHost).replaceAll('[crlf]', crlf).replaceAll('[lf]', String.fromCharCodes([10])).replaceAll('[port]', identifiants.payloadHost.contains(':') ? identifiants.payloadHost.split(':').last : '443').replaceAll('[host_only]', identifiants.payloadHost.split(':').first);
          final server = await ServerSocket.bind('127.0.0.1', 0);
          _tunnelServer = server;
          server.listen((local) {
            var headerOk = false;
            var buf = <int>[];
            var pendingLocal = <int>[];
            raw.listen((data) {
              if (!headerOk) {
                buf.addAll(data);
                final s = utf8.decode(buf, allowMalformed: true);
                // Payload double NPV = 2 requêtes -> attendre 2x CRLFCRLF
                // AUTO: on ne compte plus les 200 (1x ou 2x selon yamo), on cherche SSH-2.0
                final idxSsh = s.indexOf('SSH-2.0');
                if (idxSsh < 0) {
                  if (s.contains('400') || s.contains('403') || s.contains('404')) { LogService.instance.add('CONNECT -> refusé'); local.close(); raw.close(); return; }
                  return;
                }
                final idx = idxSsh;
                if (idx < 0) return;
                if (!s.contains('200')) { LogService.instance.add('CONNECT -> refusé'); local.close(); raw.close(); return; }
                LogService.instance.add('CONNECT -> 200 OK');
                headerOk = true;
                final rest = buf.sublist(idx); // depuis SSH-2.0, pas depuis fin du header
                if (rest.isNotEmpty) local.add(rest);
                if (pendingLocal.isNotEmpty) { raw.add(pendingLocal); pendingLocal = <int>[]; }
              } else { local.add(data); }
            }, onDone: () => local.close(), onError: (_) => local.close());
            local.listen((d) { if (headerOk) { raw.add(d); } else { pendingLocal.addAll(d); } }, onDone: () => raw.close(), onError: (_) => raw.close());
            if (!payload.endsWith(crlf + crlf)) { payload += crlf + crlf; }
            raw.write(payload);
          });
          sshSocket = await SSHSocket.connect('127.0.0.1', server.port);
          LogService.instance.add('Tunnel -> prêt');
        } catch (e) {
          LogService.instance.add('Proxy -> échec: $e');
          LogService.instance.add('Proxy -> pas de fallback direct sans data');
          rethrow;
        }
      } else { sshSocket = await SSHSocket.connect(identifiants.host, identifiants.port); }
      final socket = sshSocket;
      final client = SSHClient(
        socket,
        username: identifiants.username,
        onPasswordRequest: () => identifiants.password,
        handshakeTimeout: const Duration(seconds: 30),
        authTimeout: const Duration(seconds: 30),
      );
      LogService.instance.add('Handshake SSH...');
      await client.authenticated;
      LogService.instance.add('Auth -> OK');
      // FIX 1082 FINAL: ne plus forcer 1082, prendre le 1er port libre
      for (var portTest = 1082; portTest <= 1182; portTest++) {
        try {
          final test = await ServerSocket.bind('127.0.0.1', portTest);
          await test.close();
          portProxySocksLocal = portTest;
          break;
        } catch (_) {
          continue;
        }
      }
      // FIX PORT LIBRE: 1er port libre 1082-1182
      for (var portTest = 1082; portTest <= 1182; portTest++) {
        try { final test = await ServerSocket.bind('127.0.0.1', portTest); await test.close(); portProxySocksLocal = portTest; break; } catch (_) { continue; }
      }
      _client = client;
      // FIX 1082: _client avant forwardDynamic sinon fuite + retry 3x
      Object? lastErr;
      for (var i = 0; i < 3; i++) {
        try {
          await client.forwardDynamic(bindHost: '127.0.0.1', bindPort: portProxySocksLocal, options: const SSHDynamicForwardOptions());
          lastErr = null;
          break;
        } catch (e) {
          lastErr = e;
          await Future.delayed(const Duration(milliseconds: 800));
        }
      }
      if (lastErr != null) throw lastErr;
      status = KCVpnStatus.connecte; try { SharedPreferences.getInstance().then((pr) => pr.setBool('kc_etait_connecte', true)); } catch (_) {};
      LogService.instance.add('Connecté');
      _demarrerCourbeTemps();
      _demarrerWatchdog();
      try {
        final ok = await VpnNativeBridge().demarrer(port: portProxySocksLocal);
        LogService.instance.add(ok ? 'VPN -> TUN démarré' : 'VPN -> refusé par Android');
        Future.delayed(const Duration(seconds: 3), () async {
          try {
            final s = await VpnNativeBridge().stats();
            LogService.instance.add('VPN -> stats $s');
            final journal = await VpnNativeBridge().journal();
            LogService.instance.add(journal.isEmpty ? 'VPN -> service jamais démarré' : journal);
          } catch (e) {
            LogService.instance.add('VPN -> diagnostic: $e');
          }
        });
      } catch (e) {
        LogService.instance.add('VPN -> natif manquant: $e');
      }
      client.done.then((_) async {
        if (status == KCVpnStatus.connecte) {
          status = KCVpnStatus.deconnecte;
          try { await VpnNativeBridge().arreter(); } catch (_) {} // Kill-switch : pas de fuite en direct
          _watchdogTimer?.cancel();
          await _tentativeReconnect("ssh mort");
          if (status == KCVpnStatus.connecte) return; // Reconnect reussi : ne pas ecraser la nouvelle session
          vitesseDownKoS = 0;
          vitesseUpKoS = 0;
          _timerCourbe?.cancel();
          notifyListeners();
        }
      });
    } catch (e) {
      status = KCVpnStatus.erreur;
      dernierMessageErreur = 'Connexion SSH impossible : $e';
      LogService.instance.add('Erreur: $e');
      await _nettoyer();
    }
    notifyListeners();
  }

  void _demarrerCourbeTemps() {
    _timerCourbe?.cancel();
    _timerCourbe = Timer.periodic(const Duration(seconds: 1), (_) async {
      // Vitesse reelle depuis le TUN natif, pas depuis Dart
      try {
        final s = await VpnNativeBridge().stats();
        if (s.length >= 4 && _derniereStats != null && _derniereStats!.length >= 4) {
          final dTx = (s[1] - _derniereStats![1]).clamp(0, 100000000);
          final dRx = (s[3] - _derniereStats![3]).clamp(0, 100000000);
          vitesseUpKoS = dTx / 1024.0;
          vitesseDownKoS = dRx / 1024.0;
          octetsUpAujourdhui += dTx; octetsUpCumule += dTx;
          octetsDownAujourdhui += dRx; octetsDownCumule += dRx; _sauverCumul();
        }
        _derniereStats = List<int>.from(s);
      } catch (_) {}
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

  /// Appele quand tu reviens dans l'app (resumed).
  /// Si stats natives figees 2s alors que status=connecte -> tunnel mort, Dart mort.
  /// Au retour dans l'app : si on etait connecte avant kill / fond, on relance avec les derniers identifiants.
  Future<bool> reconnecterSiDeconnecte() async {
    if (estConnecte || status == KCVpnStatus.connexionEnCours) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('kc_etait_connecte') != true) return false;
    final id = _dernierIdentifiants;
    if (id == null) return false;
    LogService.instance.add('Retour app - reconnexion auto...');
    await connecter(id);
    return estConnecte;
  }

  Future<bool> reconnecterSiFige() async {
    if (!estConnecte) return false;
    final id = _dernierIdentifiants;
    if (id == null) return false;
    try {
      final s1 = await VpnNativeBridge().stats();
      await Future.delayed(const Duration(seconds: 2));
      final s2 = await VpnNativeBridge().stats();
      // stats = [txPackets, txBytes, rxPackets, rxBytes] ou vide
      final fige = s1.isNotEmpty && s2.isNotEmpty && s1.toString() == s2.toString();
      if (!fige) return false;
      LogService.instance.add('Tunnel figé, reconnexion auto...');
      await deconnecter();
      await Future.delayed(const Duration(milliseconds: 500));
      await connecter(id);
      return true;
    } catch (e) {
      LogService.instance.add('Reconnect auto echec: $e');
      return false;
    }
  }


  void _demarrerWatchdog() {
    _watchdogTimer?.cancel();
    _statsFigees = 0; _tentativesReconnect = 0;
    _watchdogTimer = Timer.periodic(const Duration(seconds: 20), (_) async {
      if (status != KCVpnStatus.connecte || _reconnexionEnCours) return;
      try {
        final s = await VpnNativeBridge().stats();
        if (s.length >= 4) {
          if (_statsPrecedentesWatchdog != null && s[1] == _statsPrecedentesWatchdog![1] && s[3] == _statsPrecedentesWatchdog![3]) {
            _statsFigees++;
            LogService.instance.add('Watchdog: stats figees x$_statsFigees');
            if (_statsFigees >= 2) { _statsFigees = 0; await _tentativeReconnect('stats figees'); }
          } else { _statsFigees = 0; }
          _statsPrecedentesWatchdog = List<int>.from(s);
        }
      } catch (_) {}
    });
  }
  Future<void> _tentativeReconnect(String raison) async {
    if (_reconnexionEnCours) return;
    final id = _dernierIdentifiants;
    if (id == null) return;
    if (_tentativesReconnect >= 5) { LogService.instance.add('Watchdog: abandon apres 5 essais ($raison)'); return; }
    _reconnexionEnCours = true; _tentativesReconnect++;
    try {
      LogService.instance.add('Watchdog: reconnect ${_tentativesReconnect}/5 ($raison)');
      final delai = Duration(seconds: 2 * _tentativesReconnect);
      await deconnecter();
      await Future.delayed(delai);
      if (status == KCVpnStatus.deconnecte) await connecter(id);
      if (status == KCVpnStatus.connecte) _tentativesReconnect = 0;
    } catch (e) { LogService.instance.add('Watchdog: reconnect echec: $e'); }
    finally { _reconnexionEnCours = false; }
  }
  Future<void> deconnecter() async { _watchdogTimer?.cancel(); _statsFigees = 0;
    try { (await SharedPreferences.getInstance()).setBool('kc_etait_connecte', false); } catch (_) {}
    await _nettoyer();
    status = KCVpnStatus.deconnecte;
    vitesseDownKoS = 0;
    vitesseUpKoS = 0;
    notifyListeners();
  }

  Future<void> _nettoyer() async {
    _timerCourbe?.cancel();
    try { await VpnNativeBridge().arreter(); } catch (_) {}
    try { _client?.close(); } catch (_) {}
    _client = null;
    try { await _tunnelServer?.close(); } catch (_) {}
    _tunnelServer = null;
    await Future.delayed(const Duration(milliseconds: 800));
  }

  double get totalGoCumule => (octetsDownCumule + octetsUpCumule) / (1024 * 1024 * 1024);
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
