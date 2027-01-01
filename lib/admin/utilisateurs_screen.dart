import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/forfait.dart';
import '../services/admin_api_service.dart';
import '../theme/app_theme.dart';

/// Écran Admin > Utilisateurs, branché sur la vraie API Admin ShaHaN
/// (login, list, create, revoke, unrevoke) — l'API elle-même n'est pas
/// modifiée, ce fichier ne fait que la consommer.
class UtilisateursScreen extends StatefulWidget {
  const UtilisateursScreen({super.key});

  @override
  State<UtilisateursScreen> createState() => _UtilisateursScreenState();
}

class _UtilisateursScreenState extends State<UtilisateursScreen> {
  final _api = AdminApiService();
  final _emailCtrl = TextEditingController(text: 'KC@gmai.com');
  final _passwordCtrl = TextEditingController();

  bool _connecte = false;
  bool _chargement = false;
  String? _erreur;
  List<UtilisateurShahan> _utilisateurs = [];
  int _multiuserCreation = 1;

  Future<void> _seConnecter() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final ok = await _api.login(_emailCtrl.text.trim(), _passwordCtrl.text);
      if (!ok) {
        setState(() => _erreur = 'Identifiants admin refuses');
      } else {
        setState(() => _connecte = true);
        await _rafraichir();
      }
    } catch (e) {
      setState(() => _erreur = e.toString());
    } finally {
      setState(() => _chargement = false);
    }
  }

  Future<void> _testerConnexion() async {
    setState(() => _chargement = true);
    try {
      final d = await _api.testerConnexion();
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(d.ok ? 'Connexion OK' : 'Connexion ECHOUEE'),
          content: Text('URL:\n${d.url}\n\nCode: ${d.codeHttp ?? '-'}' + (d.erreur != null ? '\n\nErreur: ${d.erreur}' : '') + '\n\nReponse:\n${d.corpsBrut.isEmpty ? '(vide)' : d.corpsBrut}'),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Fermer'))],
        ),
      );
    } catch (e) {
      setState(() => _erreur = e.toString());
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _rafraichir() async {
    setState(() => _chargement = true);
    try {
      _utilisateurs = await _api.list();
    } catch (e) {
      _erreur = e.toString();
    } finally {
      setState(() => _chargement = false);
    }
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

    final usernameCtrl = TextEditingController();
    final payloadCtrl = TextEditingController(text: 'yamo.mtn.cm:80');
    final payloadTemplateCtrl = TextEditingController(text: 'CONNECT [host] HTTP/1.1[crlf]Host: [host][crlf]Connection: keep-alive[crlf][crlf]');
    final passwordCtrl = TextEditingController();
    final valide = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouveau compte SSH'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: usernameCtrl,
              decoration: const InputDecoration(labelText: 'Username'),
            ),
            TextField(
              controller: payloadCtrl,
              decoration: const InputDecoration(labelText: 'CONNECT Host (ex: yamo.mtn.cm:80)'),
            ),
            TextField(
              controller: payloadTemplateCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Payload Template (ex: CONNECT [host] HTTP/1.1[crlf]Host: [host][crlf][crlf])'),
            ),
            TextField(
              controller: passwordCtrl,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Créer')),
        ],
      ),
    );
    if (valide != true || !mounted) return;

    setState(() => _chargement = true);
    try {
      final resCree = await _api.creerAvecCode(
        username: usernameCtrl.text.trim(),
        password: passwordCtrl.text,
        traffic: forfaitChoisi.volumeGo.toInt(),
        multiuser: _multiuserCreation,
        days: forfaitChoisi.dureeJours,
        payloadHost: payloadCtrl.text.trim().isEmpty ? 'yamo.mtn.cm:80' : payloadCtrl.text.trim(),
        payloadTemplate: payloadTemplateCtrl.text.trim(),
      );
      await _rafraichir();
      if (!mounted) return;
      final codeCree = (resCree['code'] as String?) ?? '';
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Compte cree'),
          content: Text('Username: ${usernameCtrl.text.trim()}\nMot de passe: ${passwordCtrl.text}\n\nCODE A DONNER AU CLIENT:\n$codeCree\n\nLe client tape ce CODE sur l ecran d accueil.'),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
    } catch (e) {
      setState(() => _erreur = e.toString());
    } finally {
      setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Utilisateurs - Admin')),
      floatingActionButton: _connecte
          ? FloatingActionButton.extended(
              onPressed: _creerUtilisateur,
              icon: const Icon(Icons.add),
              label: const Text('Nouveau compte'),
            )
          : null,
      body: !_connecte ? _carteLoginAdmin() : _listeUtilisateurs(),
    );
  }

  Widget _carteLoginAdmin() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Connexion Admin ShaHaN',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 12),
              TextField(
                controller: _emailCtrl,
                decoration: const InputDecoration(labelText: 'Email admin'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Mot de passe'),
              ),
              const SizedBox(height: 16),
              if (_erreur != null) ...[
                Text(_erreur!, style: const TextStyle(color: KCColors.danger)),
                const SizedBox(height: 8),
              ],
              OutlinedButton(
                onPressed: _chargement ? null : _testerConnexion,
                child: const Text('Tester la connexion'),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _chargement ? null : _seConnecter,
                child: _chargement
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Se connecter'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _listeUtilisateurs() {
    if (_chargement) return const Center(child: CircularProgressIndicator());
    if (_erreur != null) return Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(_erreur!, style: const TextStyle(color: KCColors.danger))));
    if (_utilisateurs.isEmpty) {
      return const Center(child: Text('Aucun utilisateur pour le moment'));
    }
    return RefreshIndicator(
      onRefresh: _rafraichir,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _utilisateurs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _carteUtilisateur(_utilisateurs[i]),
      ),
    );
  }

  Widget _carteUtilisateur(UtilisateurShahan u) {
    final couleur = u.enable ? KCColors.green : KCColors.danger;
    return Card(
      child: ListTile(
        leading: Icon(Icons.sim_card, color: couleur),
        title: Text(u.username),
        subtitle: Text(
          '${u.payloadHost.isNotEmpty ? "CONNECT ${u.payloadHost} - " : ""}${u.code.isNotEmpty ? "Code: ${u.code} - " : ""}${u.traffic} Go - ${u.days} j - ${u.multiuser} appareil(s) - ${u.enable ? "actif" : "revoque"}',
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (action) async {
            if (action == 'info') {
              await showDialog(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text('Info - ${u.username}'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Username: ${u.username}'),
                        Text('Code: ${u.code}'),
                        Text('Statut: ${u.enable ? 'Actif' : 'Revoque'}'),
                        Text('CONNECT Host: ${u.payloadHost}'),
                        Text('Payload Template: ${u.payloadTemplate.isEmpty ? '(vide)' : u.payloadTemplate}'),
                        Text('Traffic: ${u.traffic} Go'),
                        Text('Appareils max: ${u.multiuser}'),
                        Text('Jours: ${u.days}'),
                      ],
                    ),
                  ),
                  actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Fermer'))],
                ),
              );
              return;
            }
            if (action == 'copier') {
              await Clipboard.setData(ClipboardData(text: u.code));
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code copie')));
              return;
            }
            if (action == 'modifier') {
              final ctrl = TextEditingController(text: u.payloadHost.isNotEmpty ? u.payloadHost : 'yamo.mtn.cm:80');
              final ctrlTpl = TextEditingController(text: u.payloadTemplate);
              final ctrlMulti = TextEditingController(text: u.multiuser.toString());
              final ctrlTraffic = TextEditingController(text: u.traffic.toString());
              final ctrlDays = TextEditingController(text: u.days.toString());
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text('Modifier ${u.username}'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'CONNECT Host')),
                        TextField(controller: ctrlTpl, maxLines: 3, decoration: const InputDecoration(labelText: 'Payload Template')),
                        TextField(controller: ctrlMulti, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Appareils max (multiuser)')),
                        TextField(controller: ctrlTraffic, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Traffic Go')),
                        TextField(controller: ctrlDays, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Jours')),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
                    TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Enregistrer')),
                  ],
                ),
              );
              if (ok == true) {
                try {
                  await _api.modifierPayloadHost(u.id, ctrl.text.trim());
                  if (ctrlTpl.text.trim().isNotEmpty) await _api.modifierPayloadTemplate(u.id, ctrlTpl.text.trim());
                  final m = int.tryParse(ctrlMulti.text.trim());
                  if (m != null && m != u.multiuser) await _api.modifierMultiuser(u.id, m);
                  final tr = int.tryParse(ctrlTraffic.text.trim());
                  if (tr != null && tr != u.traffic) await _api.modifierTraffic(u.id, tr);
                  final dj = int.tryParse(ctrlDays.text.trim());
                  if (dj != null && dj != u.days) await _api.modifierDays(u.id, dj);
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Modifie')));
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Echec modification: $e')));
                }
              }
              await _rafraichir();
              return;
            }
            if (action == 'supprimer') {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text('Supprimer ${u.username} ?'),
                  content: const Text('Suppression definitive du user SSH + code.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
                    TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
                  ],
                ),
              );
              if (ok == true) await _api.supprimer(u.id);
            }
            if (action == 'revoquer') await _api.revoquer(u.id);
            if (action == 'derevoquer') await _api.derevoquer(u.id);
            await _rafraichir();
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'info', child: Text('Info')),
            const PopupMenuItem(value: 'copier', child: Text('Copier le code')),
            const PopupMenuItem(value: 'modifier', child: Text('Modifier')),
            const PopupMenuItem(value: 'supprimer', child: Text("Supprimer l utilisateur")),
            if (u.enable)
              const PopupMenuItem(value: 'revoquer', child: Text('Revoquer'))
            else
              const PopupMenuItem(value: 'derevoquer', child: Text('De-revoquer')),
          ],
        ),
      ),
    );
  }
}
