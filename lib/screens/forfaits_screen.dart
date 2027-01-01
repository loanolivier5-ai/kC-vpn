import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/forfait.dart';
import '../theme/app_theme.dart';
import '../config/app_config.dart';

/// Numéro WhatsApp admin unique pour souscrire à un forfait.
// Numero WhatsApp : voir AppConfig.whatsappNumero (1 seul endroit).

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
    final uri = Uri.parse('https://wa.me/${AppConfig.whatsappNumero}?text=$message');
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Impossible d ouvrir WhatsApp. Numero : ${AppConfig.whatsappAffichage} (copie-le)')));
      }
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('WhatsApp non disponible. Numero : ${AppConfig.whatsappAffichage}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forfaits')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: forfaits.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return const Text(
              '1 · Choisis   ·   2 · Paie sur WhatsApp   ·   3 · Reçois ton code',
              style: TextStyle(color: KCColors.textMuted, fontSize: 13),
            );
          }
          return _carteForfait(context, forfaits[index - 1]);
        },
      ),
    );
  }

  Widget _carteForfait(BuildContext context, Forfait f) {
    final prixTexte = f.prixFcfa == 0
        ? 'Gratuit'
        : '${f.prixFcfa.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]} ')} F';
    final volumeTexte = f.volumeGo == 0 ? 'Illimité' : '${f.volumeGo.toStringAsFixed(0)} Go';

    final misEnAvant = f.badge == 'BEST SELLER';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _ouvrirWhatsApp(context, f),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: misEnAvant ? KCColors.green : KCColors.stroke, width: misEnAvant ? 2 : 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.nom, style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text('$volumeTexte • ${f.dureeJours} jours', style: const TextStyle(color: KCColors.textMuted)),
                      if (f.badge != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            border: Border.all(color: KCColors.green),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            f.badge!,
                            style: const TextStyle(fontSize: 11, color: KCColors.green, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(prixTexte,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 18, color: KCColors.green)),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: () => _ouvrirWhatsApp(context, f), child: const Text('Choisir')),
              ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
