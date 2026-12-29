import 'package:flutter/material.dart';
import '../models/forfait.dart';
import '../theme/app_theme.dart';

/// Seuil de rentabilité fixé par l'utilisateur (ne force jamais
/// l'augmentation des prix, sert uniquement d'indicateur).
const double seuilRentabiliteCible = 79.0;

class LigneRentabilite {
  final Forfait forfait;
  final double coutEstime;
  final double marge;
  final double pourcentBenefice;
  final int ventesNecessairesPourRembourserServeur;

  LigneRentabilite({
    required this.forfait,
    required this.coutEstime,
    required this.marge,
    required this.pourcentBenefice,
    required this.ventesNecessairesPourRembourserServeur,
  });
}

/// Calcule la rentabilité de chaque forfait à partir des coûts mensuels
/// saisis par l'admin. Le coût par forfait est réparti au prorata du
/// volume de data (hypothèse simple, modifiable si besoin).
List<LigneRentabilite> calculerRentabilite({
  required List<Forfait> forfaits,
  required double coutServeurMensuel,
  required double autresAchatsMensuels,
}) {
  final coutTotalMensuel = coutServeurMensuel + autresAchatsMensuels;

  // Répartition du coût total au prorata du volume (les forfaits
  // illimités sont traités avec un volume de référence de 100 Go).
  final volumeTotalReference = forfaits.fold<double>(
      0, (s, f) => s + (f.volumeGo == 0 ? 100 : f.volumeGo));

  return forfaits.map((f) {
    final volumeRef = f.volumeGo == 0 ? 100 : f.volumeGo;
    final partCout = volumeTotalReference == 0
        ? 0.0
        : (volumeRef / volumeTotalReference) * coutTotalMensuel;

    final marge = f.prixFcfa - partCout;
    final pourcent = f.prixFcfa == 0 ? 0.0 : (marge / f.prixFcfa) * 100;
    final ventesPourRembourser =
        f.prixFcfa == 0 ? 0 : (coutTotalMensuel / f.prixFcfa).ceil();

    return LigneRentabilite(
      forfait: f,
      coutEstime: partCout,
      marge: marge,
      pourcentBenefice: pourcent,
      ventesNecessairesPourRembourserServeur: ventesPourRembourser,
    );
  }).toList();
}

class RentabiliteScreen extends StatefulWidget {
  const RentabiliteScreen({super.key});

  @override
  State<RentabiliteScreen> createState() => _RentabiliteScreenState();
}

class _RentabiliteScreenState extends State<RentabiliteScreen> {
  final _coutServeurCtrl = TextEditingController(text: '15000');
  final _autresAchatsCtrl = TextEditingController(text: '5000');

  @override
  Widget build(BuildContext context) {
    final coutServeur = double.tryParse(_coutServeurCtrl.text) ?? 0;
    final autresAchats = double.tryParse(_autresAchatsCtrl.text) ?? 0;
    final coutTotal = coutServeur + autresAchats;

    final lignes = calculerRentabilite(
      forfaits: forfaitsParDefaut,
      coutServeurMensuel: coutServeur,
      autresAchatsMensuels: autresAchats,
    );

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
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Coût total mensuel : ${coutTotal.toStringAsFixed(0)} F',
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...lignes.map((l) => _carteLigne(context, l)),
        ],
      ),
    );
  }

  Widget _carteLigne(BuildContext context, LigneRentabilite l) {
    final atteint = l.pourcentBenefice >= seuilRentabiliteCible;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.forfait.nom, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text('Prix de vente : ${l.forfait.prixFcfa} F'),
            Text('Coût estimé (part du mois) : ${l.coutEstime.toStringAsFixed(0)} F'),
            Text('Marge : ${l.marge.toStringAsFixed(0)} F'),
            Text('% bénéfice : ${l.pourcentBenefice.toStringAsFixed(1)} %'),
            Text('Ventes pour rembourser le serveur (100%) : '
                '${l.ventesNecessairesPourRembourserServeur}'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: (atteint ? KCColors.green : KCColors.danger).withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                atteint
                    ? 'Objectif de rentabilité atteint'
                    : 'En dessous de ${seuilRentabiliteCible.toStringAsFixed(0)}% avec ce prix',
                style: TextStyle(
                    color: atteint ? KCColors.green : KCColors.danger,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
