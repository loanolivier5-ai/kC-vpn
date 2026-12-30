import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config_service.dart';

/// Un utilisateur tel que renvoyé par l'API Admin ShaHaN (?act=list).
class UtilisateurShahan {
  final int id;
  final String username;
  final int traffic;
  final int multiuser;
  final int days;
  final bool enable;

  UtilisateurShahan({
    required this.id,
    required this.username,
    required this.traffic,
    required this.multiuser,
    required this.days,
    required this.enable,
  });

  factory UtilisateurShahan.fromJson(Map<String, dynamic> j) => UtilisateurShahan(
        id: (j['id'] as num).toInt(),
        username: j['username'] as String,
        traffic: (j['traffic'] as num?)?.toInt() ?? 0,
        multiuser: (j['multiuser'] as num?)?.toInt() ?? 1,
        days: (j['days'] as num?)?.toInt() ?? 0,
        enable: j['enable'] == true || j['enable'] == 'true',
      );
}

/// Parle à l'API Admin ShaHaN déjà en place (/p/admin-api/index.php).
/// Ne modifie rien côté serveur : consomme exactement les actions
/// existantes (login, list, create, revoke, unrevoke, logout).
///
/// L'API utilise une session PHP : on récupère le cookie renvoyé par
/// ?act=login et on le renvoie sur chaque appel suivant.
class AdminApiService {
  final ConfigService _configService = ConfigService();
  String? _cookieSession;

  Future<Uri> _uri(String act) async {
    final base = await _configService.getApiAdminUrl();
    return Uri.parse('$base?act=$act');
  }

  Map<String, String> get _entetes =>
      _cookieSession != null ? {'cookie': _cookieSession!} : {};

  void _memoriserCookie(http.Response reponse) {
    final setCookie = reponse.headers['set-cookie'];
    if (setCookie != null) {
      // On ne garde que la paire nom=valeur, avant le premier ';'.
      _cookieSession = setCookie.split(';').first;
    }
  }

  Future<bool> login(String email, String password) async {
    final reponse = await http
        .post(await _uri('login'), headers: _entetes, body: {
      'email': email,
      'password': password,
    }).timeout(const Duration(seconds: 15));

    _memoriserCookie(reponse);
    final data = jsonDecode(reponse.body) as Map<String, dynamic>;
    return data['ok'] == true;
  }

  Future<void> logout() async {
    await http.post(await _uri('logout'), headers: _entetes);
    _cookieSession = null;
  }

  Future<List<UtilisateurShahan>> list() async {
    final reponse = await http
        .get(await _uri('list'), headers: _entetes)
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(reponse.body) as Map<String, dynamic>;
    final liste = (data['users'] as List).cast<Map<String, dynamic>>();
    return liste.map(UtilisateurShahan.fromJson).toList();
  }

  Future<int> creer({
    required String username,
    required String password,
    required int traffic,
    required int multiuser,
    required int days,
  }) async {
    final reponse = await http.post(await _uri('create'), headers: _entetes, body: {
      'username': username,
      'password': password,
      'traffic': traffic.toString(),
      'multiuser': multiuser.toString(),
      'days': days.toString(),
    }).timeout(const Duration(seconds: 15));
    final data = jsonDecode(reponse.body) as Map<String, dynamic>;
    if (data['ok'] != true) {
      throw Exception('Création refusée par le serveur');
    }
    return (data['id'] as num).toInt();
  }

  Future<void> revoquer(int id) async {
    await http.post(await _uri('revoke'), headers: _entetes, body: {'id': id.toString()});
  }

  Future<void> derevoquer(int id) async {
    await http.post(await _uri('unrevoke'), headers: _entetes, body: {'id': id.toString()});
  }
}
