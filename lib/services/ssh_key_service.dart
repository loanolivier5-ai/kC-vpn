import 'package:dartssh2/dartssh2.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SshKeyService {
  static const _storage = FlutterSecureStorage();
  static const _clePrivee = 'kc_ssh_key_orange';
  static const _clePublique = 'kc_ssh_pub_orange';

  static Future<String> getClePublique() async {
    var pub = await _storage.read(key: _clePublique);
    if (pub != null && pub.isNotEmpty) return pub;

    // Génération automatique Ed25519
    final paire = SSHKeyPair.generateEd25519();
    final priveePem = paire.toPem();
    final pubSsh = paire.toPublicKey();

    await _storage.write(key: _clePrivee, value: priveePem);
    await _storage.write(key: _clePublique, value: pubSsh);
    return pubSsh;
  }

  static Future<String> getClePriveePem() async {
    final pem = await _storage.read(key: _clePrivee);
    if (pem == null) throw Exception('Clé non générée');
    return pem;
  }
}
