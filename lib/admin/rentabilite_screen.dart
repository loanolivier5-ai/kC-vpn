import 'package:flutter/material.dart';
import '../models/forfait.dart';
import '../theme/app_theme.dart';

// V2 : Marge = Revenus - Coûts. Coût de base = 20 000 F (serveur + autres).
// Si marge < 0 -> "Objectif non atteint" rouge, sinon vert.
const double coutBaseMensuel = 20000;

class RentabiliteScreen extends StatefulWidget {
  const RentabiliteScreen({super.key});
  @override
  State<RentabiliteScreen> createState() => _RentabiliteScreenState();
}

class _RentabiliteScreenState extends State<RentabiliteScreen> {
  final _revenusCtrl = TextEditingController(text: '0');
  final _coutServeurCtrl = TextEditingController(text: '15000');
  final _autresAchatsCtrl = TextEditingController(text: '5000');

  @override
  Widget build(BuildContext context) {
    final revenus = double.tryParse(_revenusCtrl.text) ?? 0;
    final coutServeur = double.tryParse(_coutServeurCtrl.text) ?? 0;
    final autresAchats = double.tryParse(_autresAchatsCtrl.text) ?? 0;
    final coutTotal = coutServeur + autresAchats;
    final marge = revenus - coutTotal;
    final atteint = marge >= 0;
    final totalFlux = revenus + coutTotal;
    final partRevenus = totalFlux <= 0 ? 0.0 : (revenus / totalFlux).clamp(0.0, 1.0);
    final maxPrix = forfaitsParDefaut.fold<int>(1, (m, e) => e.prixFcfa > m ? e.prixFcfa : m);

    return Scaffold(
      appBar: AppBar(title: const Text('Rentabilité - Admin')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _revenusCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Revenus du mois (F) - réel depuis la base'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _coutServeurCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Coût serveur / mois (F)'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _autresAchatsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Autres achats / mois (F)'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Coût total mensuel : ${coutTotal.toStringAsFixed(0)} F', style: Theme.of(context).textTheme.titleLarge),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Formule : Revenus - ${coutTotal.toStringAsFixed(0)} F', style: Theme.of(context).textTheme.bodyMedium),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: (atteint ? KCColors.green : KCColors.danger).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Marge : ${marge.toStringAsFixed(0)} F', style: TextStyle(color: atteint ? KCColors.green : KCColors.danger, fontWeight: FontWeight.bold, fontSize: 18)),
                        const SizedBox(height: 4),
                        Text(atteint ? 'Objectif atteint' : 'Objectif non atteint', style: TextStyle(color: atteint ? KCColors.green : KCColors.danger, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Revenus vs Couts', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: partRevenus, minHeight: 10, backgroundColor: KCColors.danger, valueColor: const AlwaysStoppedAnimation<Color>(KCColors.green))),
            const SizedBox(height: 8),
            Text('Revenus: ${revenus.toStringAsFixed(0)} F  -  Couts: ${coutTotal.toStringAsFixed(0)} F'),
            Text('Marge: ${marge.toStringAsFixed(0)} F', style: TextStyle(fontWeight: FontWeight.bold, color: atteint ? KCColors.green : KCColors.danger)),
          ]))),
          const SizedBox(height: 16),
          ...forfaitsParDefaut.map((f) => _carteForfait(context, f, revenus, coutTotal, maxPrix)),
        ],
      ),
    );
  }

  Widget _carteForfait(BuildContext context, Forfait f, double revenus, double coutTotal, int maxPrix) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.nom, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text('Prix de vente : ${f.prixFcfa} F'),
            Text('Volume : ${f.volumeGo == 0 ? '∞' : '${f.volumeGo} Go'}'),
            const SizedBox(height: 10),
            ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: (f.prixFcfa / maxPrix).clamp(0.0, 1.0), minHeight: 6, backgroundColor: KCColors.greenDim, valueColor: const AlwaysStoppedAnimation<Color>(KCColors.green))),
          ],
        ),
      ),
    );
  }
}
