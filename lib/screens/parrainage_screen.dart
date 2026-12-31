import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
class ParrainageScreen extends StatelessWidget {
  final String token; final int nombreParrains;
  const ParrainageScreen({super.key, required this.token, required this.nombreParrains});
  @override
  Widget build(BuildContext context) {
    final lien = 'Parraine 5 amis = 1 Go gratuit ! Mon code KC-VPN : ${token.isEmpty ? "Commande sur WhatsApp +237 679682272" : token}';
    return Scaffold(
      appBar: AppBar(title: const Text('Parrainer un ami')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Text('Parraine 5 amis = 1 Go gratuit', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Text('$nombreParrains/5 parrains'),
          const SizedBox(height: 16),
          ListTile(title: const Text('Mon Code'), subtitle: Text(token.isEmpty ? 'Aucun code' : token),
            trailing: IconButton(icon: const Icon(Icons.copy), onPressed: () {
              Clipboard.setData(ClipboardData(text: token));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code copié')));
            })),
          const SizedBox(height: 16),
          ElevatedButton.icon(onPressed: () {
            Clipboard.setData(ClipboardData(text: lien));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lien de parrainage copié')));
          }, icon: const Icon(Icons.copy), label: const Text('Copier mon lien de parrainage')),
        ]),
      ),
    );
  }
}
