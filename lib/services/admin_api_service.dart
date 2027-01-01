import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'config_service.dart';

enum TypeErreurAdmin { reseau, identifiants, reponseInvalide, serveur, config }

class ErreurAdminApi implements Exception {
  final TypeErreurAdmin type;
  final String message;
  final String? url;
  final int? codeHttp;
  final String? corpsBrut;
  ErreurAdminApi({required this.type, required this.message, this.url, this.codeHttp, this.corpsBrut});
  @override
  String toString() => message;
}

class DiagnosticConnexion {
  final String url;
  final bool ok;
  final int? codeHttp;
  final String corpsBrut;
  final String? erreur;
  DiagnosticConnexion({required this.url, required this.ok, this.codeHttp, required this.corpsBrut, this.erreur});
}

class UtilisateurShahan {
  final int id;
  final String username;
  final double traffic;
  final int multiuser;
  final int days;
  final bool enable;
  final String code;
  final String payloadHost;
  final String payloadTemplate;
  UtilisateurShahan({required this.id, required this.username, required this.traffic, required this.multiuser, required this.days, required this.enable, this.code='', this.payloadHost='yamo.mtn.cm:80', this.payloadTemplate=''});
  static int _toInt(dynamic v) { if (v is num) return v.toInt(); if (v is String) return int.tryParse(v) ?? 0; return 0; }
  static double _toDouble(dynamic v) { if (v is num) return v.toDouble(); if (v is String) return double.tryParse(v.replaceAll(',', '.')) ?? 0; return 0; }
  factory UtilisateurShahan.fromJson(Map<String, dynamic> j) => UtilisateurShahan(
        id: _toInt(j['id']),
        username: (j['username'] as String?) ?? 'sans-nom',
        traffic: _toDouble(j['traffic']),
        multiuser: _toInt(j['multiuser']) == 0 ? 1 : _toInt(j['multiuser']),
        days: _toInt(j['days']),
        enable: j['enable'] == true || j['enable'] == 'true',
        code: (j['code'] as String?) ?? '',
        payloadHost: (j['payload_host'] as String?) ?? 'yamo.mtn.cm:80',
        payloadTemplate: (j['payload_template'] as String?) ?? '',
      );
  Map<String, dynamic> toJson() => {'id': id, 'username': username, 'traffic': traffic, 'multiuser': multiuser, 'days': days, 'enable': enable, 'code': code, 'payload_host': payloadHost, 'payload_template': payloadTemplate};
}

class AdminApiService {
  final ConfigService _configService = ConfigService();    static String? _cookieSession;
    static const _secure = FlutterSecureStorage();
    static const _cleCookie = 'kc_admin_cookie';
    static const _cleEmail = 'kc_admin_email';
    static const _clePass = 'kc_admin_pass';
    Future<Map<String,String>> _entetes() async {
      _cookieSession ??= await _secure.read(key: _cleCookie);
      return _cookieSession != null ? {'cookie': _cookieSession!} : {};
    }
    Future<bool> _reloginSilencieux() async {
      final email = await _secure.read(key: _cleEmail);
      final pass = await _secure.read(key: _clePass);
      if (email == null || pass == null || email.isEmpty || pass.isEmpty) return false;
      try { return await login(email, pass); } catch (_) { return false; }
    }
Future<Uri> _uri(String act) async {
    final base = await _configService.getApiAdminUrl();
    if (base.contains('TON-IP-DU-VPS') || base.contains('TON_IP') || base.isEmpty) {
      throw ErreurAdminApi(type: TypeErreurAdmin.config, message: 'URL Admin non configuree : il reste TON-IP-DU-VPS dans Configuration Serveur. Mets 77.216.224.147 et Sauvegarder.', url: base);
    }
    return Uri.parse('$base?act=$act');
  }


  Future<void> _memoriserCookie(http.Response reponse) async {
      final setCookie = reponse.headers['set-cookie'];
      if (setCookie == null) return;
      _cookieSession = setCookie.split(';').first;
      await _secure.write(key: _cleCookie, value: _cookieSession!);
    }
    Map<String, dynamic> _decoder(http.Response r, String url) {
    try {
      final d = jsonDecode(r.body);
      if (d is Map<String, dynamic>) return d;
      throw ErreurAdminApi(type: TypeErreurAdmin.reponseInvalide, message: 'Reponse serveur invalide (pas du JSON objet).', url: url, codeHttp: r.statusCode, corpsBrut: r.body);
    } catch (e) {
      if (e is ErreurAdminApi) rethrow;
      throw ErreurAdminApi(type: TypeErreurAdmin.reponseInvalide, message: 'Reponse serveur invalide : ${r.body.length > 200 ? r.body.substring(0, 200) : r.body}', url: url, codeHttp: r.statusCode, corpsBrut: r.body);
    }
  }

  Future<DiagnosticConnexion> testerConnexion() async {
    try {
      final base = await _configService.getApiAdminUrl();
      final uri = Uri.parse('$base?act=ping');
      final r = await http.get(uri).timeout(const Duration(seconds: 10));
      return DiagnosticConnexion(url: uri.toString(), ok: r.statusCode < 500, codeHttp: r.statusCode, corpsBrut: r.body.length > 500 ? r.body.substring(0, 500) : r.body);
    } on SocketException catch (e) {
      return DiagnosticConnexion(url: await _configService.getApiAdminUrl(), ok: false, corpsBrut: '', erreur: 'Reseau / HTTP bloque : $e');
    } catch (e) {
      return DiagnosticConnexion(url: await _configService.getApiAdminUrl(), ok: false, corpsBrut: '', erreur: e.toString());
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      final uri = await _uri('login');
      final reponse = await http.post(uri, headers: await _entetes(), body: {'email': email, 'password': password}).timeout(const Duration(seconds: 15));
      await _memoriserCookie(reponse);
      if (reponse.statusCode != 200) throw ErreurAdminApi(type: TypeErreurAdmin.serveur, message: 'Serveur a repondu HTTP ${reponse.statusCode}.', url: uri.toString(), codeHttp: reponse.statusCode, corpsBrut: reponse.body);
      var data = _decoder(reponse, uri.toString());
      if (data['ok'] == true) { await _secure.write(key: _cleEmail, value: email); await _secure.write(key: _clePass, value: password); return true; }
      throw ErreurAdminApi(type: TypeErreurAdmin.identifiants, message: 'Email ou mot de passe incorrect. Serveur : ${data['message'] ?? data['error'] ?? 'login refuse'}', url: uri.toString(), codeHttp: reponse.statusCode, corpsBrut: reponse.body);
    } on ErreurAdminApi { rethrow; }
    on SocketException { throw ErreurAdminApi(type: TypeErreurAdmin.reseau, message: 'Impossible de joindre le serveur. Verifie Internet + HTTP en clair autorise pour 77.216.224.147.'); }
    on HttpException { throw ErreurAdminApi(type: TypeErreurAdmin.reseau, message: 'Connexion HTTP bloquee par Android (cleartext). Reinstalle la nouvelle APK.'); }
    catch (e) { throw ErreurAdminApi(type: TypeErreurAdmin.reseau, message: 'Erreur reseau : $e'); }
  }

  Future<void> logout() async {
    try { await http.post(await _uri('logout'), headers: await _entetes()); } catch (_) {}
    _cookieSession = null; await _secure.delete(key: _cleCookie); await _secure.delete(key: _clePass);
  }

  Future<List<UtilisateurShahan>> list() async {
    try {
      final uri = await _uri('list');
      var reponse = await http.get(uri, headers: await _entetes()).timeout(const Duration(seconds: 15));
      var data = _decoder(reponse, uri.toString());
      if (data['ok'] == false) { if (await _reloginSilencieux()) { reponse = await http.get(uri, headers: await _entetes()).timeout(const Duration(seconds: 15)); data = _decoder(reponse, uri.toString()); } if (data['ok'] == false) throw ErreurAdminApi(type: TypeErreurAdmin.identifiants, message: 'Session admin expiree, reconnecte-toi en admin (email + mot de passe).', url: uri.toString()); }
      final brut = data['users'];
      if (brut == null) throw ErreurAdminApi(type: TypeErreurAdmin.serveur, message: 'Serveur sans liste users (reponse: ${data.keys.join(',')}).', url: uri.toString());
      if (brut is! List) throw ErreurAdminApi(type: TypeErreurAdmin.serveur, message: 'Serveur a renvoye users non-liste.', url: uri.toString());
      return brut.whereType<Map<String, dynamic>>().map(UtilisateurShahan.fromJson).toList();
    } on ErreurAdminApi { rethrow; }
    catch (e) { throw ErreurAdminApi(type: TypeErreurAdmin.reseau, message: 'Liste impossible : $e'); }
  }

  Future<Map<String,dynamic>> creerAvecCode({required String username, required String password, required double traffic, required int multiuser, required int days, String payloadHost='yamo.mtn.cm:80', String payloadTemplate=''}) async {
    final uri = await _uri('create');
    final reponse = await http.post(uri, headers: await _entetes(), body: {'username': username, 'password': password, 'traffic': traffic.toString(), 'multiuser': multiuser.toString(), 'days': days.toString(), 'payload_host': payloadHost, 'payload_template': payloadTemplate}).timeout(const Duration(seconds: 15));
    final data = _decoder(reponse, uri.toString());
    if (data['ok'] != true) throw ErreurAdminApi(type: TypeErreurAdmin.serveur, message: 'Creation refusee : ${data['message'] ?? data['error'] ?? 'inconnue'}');
    return {'id': UtilisateurShahan._toInt(data['id']), 'code': data['code'] as String? ?? '', 'username': data['username'] as String? ?? ''};
  }
  Future<int> creer({required String username, required String password, required double traffic, required int multiuser, required int days, String payloadHost='yamo.mtn.cm:80', String payloadTemplate=''}) async {
    final r = await creerAvecCode(username: username, password: password, traffic: traffic, multiuser: multiuser, days: days, payloadHost: payloadHost, payloadTemplate: payloadTemplate);
    return r['id'] as int;
  }
  Future<void> supprimer(int id) async { final uri = await _uri('delete'); final reponse = await http.post(uri, headers: await _entetes(), body: {'id': id.toString()}); final data = _decoder(reponse, uri.toString()); if (data['ok'] != true) throw ErreurAdminApi(type: TypeErreurAdmin.serveur, message: 'Suppression refusee', url: uri.toString(), codeHttp: reponse.statusCode, corpsBrut: reponse.body); }
  Future<void> revoquer(int id) async { await http.post(await _uri('revoke'), headers: await _entetes(), body: {'id': id.toString()}); }
  Future<void> derevoquer(int id) async { await http.post(await _uri('unrevoke'), headers: await _entetes(), body: {'id': id.toString()}); }
  Future<void> modifierPayloadTemplate(int id, String payloadTemplate) async { final uri = await _uri('update_payload_template'); final reponse = await http.post(uri, headers: await _entetes(), body: {'id': id.toString(), 'payload_template': payloadTemplate}); final data = _decoder(reponse, uri.toString()); if (data['ok'] != true) throw ErreurAdminApi(type: TypeErreurAdmin.serveur, message: 'Modification refusee', url: uri.toString(), codeHttp: reponse.statusCode, corpsBrut: reponse.body); }
  Future<void> modifierMultiuser(int id, int multiuser) async { final uri = await _uri('update_multiuser'); final reponse = await http.post(uri, headers: await _entetes(), body: {'id': id.toString(), 'multiuser': multiuser.toString()}); final data = _decoder(reponse, uri.toString()); if (data['ok'] != true) throw ErreurAdminApi(type: TypeErreurAdmin.serveur, message: 'Modification multiuser refusee (endpoint update_multiuser manquant cote serveur ?)', url: uri.toString(), codeHttp: reponse.statusCode, corpsBrut: reponse.body); }
  Future<void> modifierTraffic(int id, double traffic) async { final uri = await _uri('update_traffic'); final reponse = await http.post(uri, headers: await _entetes(), body: {'id': id.toString(), 'traffic': traffic.toString()}); final data = _decoder(reponse, uri.toString()); if (data['ok'] != true) throw ErreurAdminApi(type: TypeErreurAdmin.serveur, message: 'Modification traffic refusee', url: uri.toString(), codeHttp: reponse.statusCode, corpsBrut: reponse.body); }
  Future<void> modifierDays(int id, int days) async { final uri = await _uri('update_days'); final reponse = await http.post(uri, headers: await _entetes(), body: {'id': id.toString(), 'days': days.toString()}); final data = _decoder(reponse, uri.toString()); if (data['ok'] != true) throw ErreurAdminApi(type: TypeErreurAdmin.serveur, message: 'Modification jours refusee', url: uri.toString(), codeHttp: reponse.statusCode, corpsBrut: reponse.body); }
  Future<void> modifierPayloadHost(int id, String payloadHost) async { final uri = await _uri('update_payload'); final reponse = await http.post(uri, headers: await _entetes(), body: {'id': id.toString(), 'payload_host': payloadHost}); final data = _decoder(reponse, uri.toString()); if (data['ok'] != true) throw ErreurAdminApi(type: TypeErreurAdmin.serveur, message: 'Modification refusee', url: uri.toString(), codeHttp: reponse.statusCode, corpsBrut: reponse.body); }
}
