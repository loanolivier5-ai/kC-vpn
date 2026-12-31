import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/forfait.dart';
import '../theme/app_theme.dart';

/// Numéro WhatsApp admin unique pour souscrire à un forfait.
const String numeroWhatsAppAdmin = '237679682272';

class ForfaitsScreen extends StatelessWidget {
  final List<Forfait> forfaits;

  ForfaitsScreen({super.key, List<Forfait>? forfaits})
    : forfaits = forfaits ?? forfaitsParDefaut;
  Future<void> _ouvrirWhatsApp(BuildContext context, Forfait f) async {
    final message = Uri.encodeComponent(
      'Bonjour, je veux souscrire au forfait ${f.nom} '
      '(${f.volumeGo == 0 ? "Illimité" : "${f.volumeGo.toStringAsFixed(0)} Go"} • '
      '${f.dureeJours} jours • ${f.prixFcfa} F).',
    );
    final uri = Uri.parse('https://wa.me/$numeroWhatsAppAdmin?text=$message');
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossible d ouvrir WhatsApp. Numero : +237 679682272 (copie-le)')));
      }
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('WhatsApp non disponible. Numero : +237 679682272')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forfaits')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: forfaits.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _carteForfait(context, forfaits[index]),
      ),
    );
  }

  Widget _carteForfait(BuildContext context, Forfait f) {
    final prixTexte = f.prixFcfa == 0
        ? 'Gratuit'
        : '${f.prixFcfa.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]} ')} F';
    final volumeTexte = f.volumeGo == 0 ? 'Illimité' : '${f.volumeGo.toStringAsFixed(0)} Go';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _ouvrirWhatsApp(context, f),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(f.nom,
                              style: Theme.of(context).textTheme.titleLarge),
                        ),
                        if (f.badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: KCColors.green.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              f.badge!,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: KCColors.green,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('$volumeTexte • ${f.dureeJours} jours'),
                  ],
                ),
              ),
              Text(prixTexte,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16, color: KCColors.green)),
            ],
          ),
        ),
      ),
    );
  }
}
