import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'config_service.dart';

class CompteSsh {
  final String username;
  final double trafficGo;
  final int days;
  final String sshHost;
  final int sshPort;
  final String sshUsername;
  final String sshPassword;
  final String payloadHost;
  final String payloadTemplate;

  CompteSsh({
    required this.username,
    required this.trafficGo,
    required this.days,
    required this.sshHost,
    required this.sshPort,
    required this.sshUsername,
    required this.sshPassword,
    this.payloadHost = 'yamo.mtn.cm:80',
    this.payloadTemplate = '',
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
      payloadHost: (j['payload'] is Map ? (j['payload']['host'] as String?) : null) ?? (j['payload_host'] as String?) ?? 'yamo.mtn.cm:80',
      payloadTemplate: (j['payload'] is Map ? (j['payload']['template'] as String?) : null) ?? (j['payload_template'] as String?) ?? '',
    );
  }
}

class ErreurClientApi implements Exception {
  final String code;
  final String message;
  ErreurClientApi(this.code, this.message);
}

class ClientApiService {
  final ConfigService _configService = ConfigService();
  static const _storage = FlutterSecureStorage();
  static const _cleJwt = 'kc_jwt';
  static const _cleCacheCompte = 'kc_compte_cache';
  static const _cleCacheCode = 'kc_code_cache';

  String _genererNonce() {
    final rnd = Random.secure();
    final bytes = List.generate(16, (_) => rnd.nextInt(256));
    return base64Url.encode(bytes);
  }

  // V2 : connexion par code KC-XXXXXX, sans mot de passe.
  // Anti-replay : nonce + timestamp envoyés, JWT stocké, jamais le code renvoyé.
  Future<CompteSsh> loginParCode({required String code, String? personalCode}) async {
    final base = await _configService.getApiClientUrl();
    final uri = Uri.parse('$base?act=login_code');
    final nonce = _genererNonce();
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    final codeNettoye = code.trim().toUpperCase();
    final perso = personalCode ?? await _storage.read(key: 'kc_mon_code') ?? '';
    Map<String, dynamic> data;
    try {
      final reponse = await http.post(uri, body: {'code': codeNettoye, 'personal_code': perso, 'nonce': nonce, 'timestamp': timestamp.toString()}).timeout(const Duration(seconds: 15));
      data = jsonDecode(reponse.body) as Map<String, dynamic>;
    } catch (_) {
      // SANS DATA : login via payload yamo -> CONNECT api:8000, comme NPV
      try {
        final dataViaPayload = await _loginViaPayload(codeNettoye, base);
        if (dataViaPayload != null) {
          data = dataViaPayload;
        } else {
          throw Exception('payload fail');
        }
      } catch (_) {
        final cacheCode = await _storage.read(key: _cleCacheCode);
      final cacheJson = await _storage.read(key: _cleCacheCompte);
      if (cacheCode == codeNettoye && cacheJson != null && cacheJson.isNotEmpty) {
        return CompteSsh.fromJson(jsonDecode(cacheJson) as Map<String, dynamic>);
      }
      throw ErreurClientApi('network', 'Erreur réseau, réessaie plus tard');
      }
    }

    if (data['ok'] != true) {
      final err = data['err'] as String? ?? 'inconnue';
      if (err == 'revoked') {
        throw ErreurClientApi('revoked', 'Compte révoqué, contacte l\'admin sur WhatsApp');
      }
      if (err == 'invalid_code') {
        throw ErreurClientApi(err, 'Code invalide, vérifie ton code KC-XXXXXX');
      }
      if (err == 'expired') {
        throw ErreurClientApi(err, 'Forfait expiré, renouvelle sur WhatsApp');
      }
      if (err == 'rate_limited') {
        throw ErreurClientApi(err, 'Trop d\'essais, attends quelques minutes');
      }
      throw ErreurClientApi(err, 'Connexion refusée ($err)');
    }

    // JWT renvoyé par le serveur : on le garde pour les prochains appels, on ne renvoie plus le code.
    final jwt = data['jwt'] as String?;
    if (jwt != null && jwt.isNotEmpty) {
      await _storage.write(key: _cleJwt, value: jwt);
    }

    await _storage.write(key: _cleCacheCode, value: codeNettoye);
    await _storage.write(key: _cleCacheCompte, value: jsonEncode(data));
    return CompteSsh.fromJson(data);
  }


  // Login via yamo : Socket -> CONNECT apiHost:8000 -> POST login_code
  Future<Map<String, dynamic>?> _loginViaPayload(String code, String base) async {
    try {
      final uriBase = Uri.parse(base);
      final apiHost = uriBase.host;
      final apiPort = uriBase.hasPort ? uriBase.port : 8000;
      final crlf = String.fromCharCodes([13, 10]);
      final payload = 'GET / HTTP/1.1\r\nHost: yamo.mtn.cm\r\n\r\nCONNECT $apiHost:$apiPort HTTP/1.1\r\nHost: yamo.mtn.cm\r\nConnection: Keep-Alive\r\n\r\n';
      final s = await Socket.connect('yamo.mtn.cm', 80, timeout: const Duration(seconds: 10));
      s.write(payload);
      // Attend 200 MTN (1 seul)
      final buf = <int>[];
      await for (final d in s.timeout(const Duration(seconds: 10))) {
        buf.addAll(d);
        final txt = String.fromCharCodes(buf);
        if (txt.contains(crlf + crlf)) break;
      }
      final head = String.fromCharCodes(buf);
      if (!head.contains('200')) { s.destroy(); return null; }
      // POST HTTP dans le tunnel
      final body = 'code=${Uri.encodeComponent(code)}&nonce=offline&timestamp=${DateTime.now().millisecondsSinceEpoch ~/ 1000}';
      final req = 'POST ${uriBase.path}?act=login_code HTTP/1.1\r\nHost: $apiHost:$apiPort\r\nContent-Type: application/x-www-form-urlencoded\r\nContent-Length: ${body.length}\r\nConnection: close\r\n\r\n$body';
      s.write(req);
      final resp = <int>[];
      await for (final d in s.timeout(const Duration(seconds: 15))) { resp.addAll(d); }
      s.destroy();
      final txt = utf8.decode(resp, allowMalformed: true);
      final idx = txt.indexOf(crlf + crlf);
      if (idx < 0) return null;
      final jsonStr = txt.substring(idx + 4).trim();
      return jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (_) { return null; }
  }

  Future<String?> getJwt() => _storage.read(key: _cleJwt);
  Future<void> effacerJwt() => _storage.delete(key: _cleJwt);

  // Ancien login gardé pour compatibilité Admin / tests, ne pas utiliser côté User.
  Future<CompteSsh> login({required String username, required String password}) async {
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
