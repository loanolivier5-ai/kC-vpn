import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/forfait.dart';
import '../models/utilisateur.dart';
import '../services/utilisateur_service.dart';
import '../theme/app_theme.dart';

class UtilisateursScreen extends StatefulWidget {
  const UtilisateursScreen({super.key});

  @override
  State<UtilisateursScreen> createState() => _UtilisateursScreenState();
}

class _UtilisateursScreenState extends State<UtilisateursScreen> {
  @override
  void initState() {
    super.initState();
    context.read<UtilisateurService>().charger();
  }

  Future<void> _creerUtilisateur() async {
    final forfaitChoisi = await showModalBottomSheet<Forfait>(
      context: context,
      builder: (context) => ListView(
        children: forfaitsParDefaut
            .map((f) => ListTile(
                  title: Text(f.nom),
                  subtitle: Text('${f.dureeJours} jours • ${f.prixFcfa} F'),
                  onTap: () => Navigator.pop(context, f),
                ))
            .toList(),
      ),
    );
    if (forfaitChoisi == null || !mounted) return;

    final utilisateur =
        await context.read<UtilisateurService>().creerUtilisateur(forfaitChoisi);

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Token créé'),
        content: SelectableText(utilisateur.token),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<UtilisateurService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Utilisateurs - Admin')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _creerUtilisateur,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau token'),
      ),
      body: service.utilisateurs.isEmpty
          ? const Center(child: Text('Aucun utilisateur pour le moment'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: service.utilisateurs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _carteUtilisateur(context, service, service.utilisateurs[i]),
            ),
    );
  }

  Widget _carteUtilisateur(BuildContext context, UtilisateurService service, Utilisateur u) {
    final statutCouleur = u.expire ? KCColors.danger : KCColors.green;
    return Card(
      child: ListTile(
        title: Text(u.token),
        subtitle: Text(
          '${u.forfaitId} • ${u.goRestants.toStringAsFixed(1)} Go restants • '
          '${u.joursRestants} j • ${u.pourcentUtilise.toStringAsFixed(0)}% utilisé',
        ),
        leading: Icon(Icons.sim_card, color: statutCouleur),
        trailing: PopupMenuButton<String>(
          onSelected: (action) {
            if (action == 'desactiver') service.desactiverUtilisateur(u.token);
            if (action == 'supprimer') service.supprimerUtilisateur(u.token);
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'desactiver', child: Text('Désactiver')),
            PopupMenuItem(value: 'supprimer', child: Text('Supprimer')),
          ],
        ),
      ),
    );
  }
}
