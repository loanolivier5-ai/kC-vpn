import 'package:dartssh2/dartssh2.dart';
import 'ssh_key_service.dart';

Future<SSHClient> connectOrangeAuto() async {
  final pem = await SshKeyService.getClePriveePem();
  final keyPair = SSHKeyPair.parse(pem);

  final client = SSHClient(
    await SSHSocket.connect('77.216.224.147', 22),
    username: 'root',
    identities: [keyPair],
  );
  return client;
}
