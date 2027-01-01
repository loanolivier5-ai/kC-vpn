import pathlib
p = pathlib.Path("lib/services/vpn_service.dart")
t = p.read_text()
# 1. Champs watchdog
if "_watchdogTimer" not in t:
    t = t.replace("  Timer? _timerCourbe;", "  Timer? _timerCourbe;\n  Timer? _watchdogTimer;\n  List<int>? _statsPrecedentesWatchdog;\n  int _statsFigees = 0;\n  int _tentativesReconnect = 0;\n  bool _reconnexionEnCours = false;", 1)
# 2. TCP_NODELAY sur le socket proxy (latence / debit)
t = t.replace("final raw = await Socket.connect(proxyHost, proxyPort, timeout: const Duration(seconds: 10));", "final raw = await Socket.connect(proxyHost, proxyPort, timeout: const Duration(seconds: 10));\n                      try { raw.setOption(SocketOption.tcpNoDelay, true); } catch (_) {}", 1)
# 3. Demarrer watchdog apres _demarrerCourbeTemps() dans connecter()
t = t.replace("      _demarrerCourbeTemps();", "      _demarrerCourbeTemps();\n      _demarrerWatchdog();", 1)
# 4. Methodes watchdog + reconnect, inserees avant deconnecter()
bloc = """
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
"""
t = t.replace("  Future<void> deconnecter() async {", bloc + "  Future<void> deconnecter() async {", 1)
# 5. Kill-switch : quand SSH meurt, on coupe le TUN natif + on tente reconnect
t = t.replace(
  "      client.done.then((_) {\n        if (status == KCVpnStatus.connecte) {                      status = KCVpnStatus.deconnecte;",
  "      client.done.then((_) async {\n        if (status == KCVpnStatus.connecte) {                      status = KCVpnStatus.deconnecte;\n          try { await VpnNativeBridge().arreter(); } catch (_) {} // Kill-switch : pas de fuite en direct\n          _watchdogTimer?.cancel();\n          await _tentativeReconnect('ssh mort');",
  1)
# 6. Arreter watchdog a la deconnexion
t = t.replace("  Future<void> deconnecter() async {", "  Future<void> deconnecter() async { _watchdogTimer?.cancel(); _statsFigees = 0;", 1)
p.write_text(t)
print("dart OK:", "_watchdogTimer" in t and "_tentativeReconnect" in t and "tcpNoDelay" in t and "Kill-switch" in t)
