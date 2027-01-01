import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/log_service.dart';
class JournalPage extends StatefulWidget {
  const JournalPage({super.key});
  @override State<JournalPage> createState() => _JournalPageState();
}
class _JournalPageState extends State<JournalPage> {
  @override void initState() { super.initState(); LogService.instance.stream.listen((_) { if (mounted) setState(() {}); }); }
  @override Widget build(BuildContext context) {
    final logs = LogService.instance.logs;
    return Scaffold(
      appBar: AppBar(title: const Text('Journal'),
        actions: [
          IconButton(icon: const Icon(Icons.copy), onPressed: () {
            Clipboard.setData(ClipboardData(text: logs.join('\n')));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Logs copiés - infos sensibles masquées')));
          }),
          IconButton(icon: const Icon(Icons.delete), onPressed: () => setState(() => LogService.instance.clear())),
        ]),
      body: logs.isEmpty
        ? const Center(child: Text('Aucun log pour le moment.\nLance une connexion.'))
        : ListView.builder(
            itemCount: logs.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Text(logs[i], style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
            ),
          ),
    );
  }
}
