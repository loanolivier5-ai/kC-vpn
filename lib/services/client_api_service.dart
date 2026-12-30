import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config_service.dart';

/// Résultat du login sur l'API client ShaHaN.
class CompteSsh {
  final String username;
  final double trafficGo;
  final int days;
  final String sshHost;
  final int sshPort;
  final String sshUsername;
  final String sshPassword;

  CompteSsh({
    required this.username,
    required this.trafficGo,
    required this.days,
    required this.sshHost,
    required this.sshPort,
    required this.sshUsername,
    required this.sshPassword,
  });

  factory CompteSsh.fromJson(Map<String, dynamic> j) {
    final ssh = j['ssh'] as Map<String, dynamic>;
    return CompteSsh(
      username: j['username'] as String,
      trafficGo: (j['traffic'] as num).toDouble(),
      days: (j['days'] as num).toInt(),
      sshHost: ssh['host'] as String,
      sshPort: (ssh['port'] as num).toInt(),
      sshUsername: ssh['username'] as String,
      sshPassword: ssh['password'] as String,
    );
  }
}

/// Erreur renvoyée par l'API (ex: compte révoqué, identifiants invalides).
class ErreurClientApi implements Exception {
  final String code; // ex: 'revoked', 'invalid'
  final String message;
  ErreurClientApi(this.code, this.message);
}

/// Appelle l'API client ShaHaN (/p/client-api/index.php) — distincte de
/// l'API Admin, elle n'expose jamais les identifiants admin, uniquement
/// le compte SSH de l'utilisateur connecté.
class ClientApiService {
  final ConfigService _configService = ConfigService();

  Future<CompteSsh> login({
    required String username,
    required String password,
  }) async {
    final base = await _configService.getApiClientUrl();
    final uri = Uri.parse('$base?act=login');

    final reponse = await http.post(
      uri,
      body: {'username': username, 'password': password},
    ).timeout(const Duration(seconds: 15));

    final data = jsonDecode(reponse.body) as Map<String, dynamic>;

    if (data['ok'] != true) {
      final err = data['err'] as String? ?? 'inconnue';
      if (err == 'revoked') {
        throw ErreurClientApi('revoked', 'Compte révoqué, contacte l\'admin');
      }
      throw ErreurClientApi(err, 'Connexion refusée ($err)');
    }

    return CompteSsh.fromJson(data);
  }
}
