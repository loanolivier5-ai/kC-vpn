import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/forfait.dart';
import '../services/admin_api_service.dart';
import '../theme/app_theme.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';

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
  bool _modeHorsLigne = false;
  int _fileAttente = 0;
  String _recherche = '';
  String _filtre = 'Tous';
  final _rechercheCtrl = TextEditingController();
  static const _secure = FlutterSecureStorage();

  Future<void> _debloquerEmpreinte() async {
    try {
      final auth = LocalAuthentication();
      final dispo = await auth.canCheckBiometrics;
      if (!dispo) { setState(() => _erreur = 'Aucune empreinte enregistree sur ce telephone. Enregistre une empreinte dans Parametres > Securite, puis reessaie.'); return; }
      final ok = await auth.authenticate(localizedReason: 'Debloquer KC-VPN Admin sans data', options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true));
      if (!ok) return;
      final prefs = await SharedPreferences.getInstance();
      final deja = prefs.getBool('kc_admin_deja_connecte') ?? false;
      if (!deja) { setState(() => _erreur = '1ere connexion avec data obligatoire, puis empreinte.'); return; }
      // Ouvre sans data, avec cache
      setState(() { _connecte = true; _modeHorsLigne = true; _erreur = null; });
      try {
        final cache = prefs.getString('kc_cache_users');
        if (cache != null) { final l = jsonDecode(cache) as List; _utilisateurs = l.map((e) => UtilisateurShahan.fromJson(e as Map<String, dynamic>)).toList(); }
        _fileAttente = (jsonDecode(prefs.getString('kc_file_creation') ?? '[]') as List).length;
      } catch (_) {}
      // Essaie sync en fond si data revenue
      try { _utilisateurs = await _api.list(); _modeHorsLigne = false; await prefs.setString('kc_cache_users', jsonEncode(_utilisateurs.map((u) => u.toJson()).toList())); await _syncFileAttente(); } catch (_) {}
      if (mounted) setState(() {});
    } catch (e) { setState(() => _erreur = 'Empreinte echouee: $e'); }
  }
  Future<void> _syncFileAttente() async {
    final prefs = await SharedPreferences.getInstance();
    final file = jsonDecode(prefs.getString('kc_file_creation') ?? '[]') as List;
    if (file.isEmpty) return;
    final restants = [];
    for (final item in file) {
      try { await _api.creerAvecCode(username: item['username'], password: item['password'], traffic: (item['traffic'] as num).toDouble(), multiuser: item['multiuser'], days: item['days'], payloadHost: item['payloadHost'], payloadTemplate: item['payloadTemplate']); }
      catch (_) { restants.add(item); }
    }
    await prefs.setString('kc_file_creation', jsonEncode(restants));
    _fileAttente = restants.length;
  }
  Future<void> _creerHorsLigne(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final file = jsonDecode(prefs.getString('kc_file_creation') ?? '[]') as List;
    file.add(data);
    await prefs.setString('kc_file_creation', jsonEncode(file));
    _fileAttente = file.length;
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sans data : enregistre hors-ligne. File: $_fileAttente. Sync auto des que data revient.')));
  }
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
        try { await _secure.write(key: 'kc_admin_email', value: _emailCtrl.text.trim()); await (await SharedPreferences.getInstance()).setBool('kc_admin_deja_connecte', true); } catch (_) {}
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
                  subtitle: Text('${f.dureeJours} jours \u2022 ${f.prixFcfa} F'),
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
        traffic: forfaitChoisi.volumeGo,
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
      await _creerHorsLigne({'username': usernameCtrl.text.trim(), 'password': passwordCtrl.text, 'traffic': forfaitChoisi.volumeGo, 'multiuser': _multiuserCreation, 'days': forfaitChoisi.dureeJours, 'payloadHost': payloadCtrl.text.trim().isEmpty ? 'yamo.mtn.cm:80' : payloadCtrl.text.trim(), 'payloadTemplate': payloadTemplateCtrl.text.trim()}); if (mounted) await showDialog(context: context, builder: (c) => AlertDialog(title: const Text('Enregistre hors-ligne'), content: Text('Sans data. Compte en file, sync auto si data revient.'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))]));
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
                child: _chargement ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Se connecter'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(onPressed: _chargement ? null : _debloquerEmpreinte, icon: const Icon(Icons.fingerprint), label: const Text('Debloquer avec empreinte - sans data')),
              const SizedBox(height: 8),
              const Text('1ere fois : avec data, email + mot de passe. Apres : empreinte, meme sans data.', style: TextStyle(color: KCColors.textMuted, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _listeUtilisateurs() {
    if (_modeHorsLigne) return Column(children: [Container(width: double.infinity, color: KCColors.greenDim, padding: const EdgeInsets.all(10), child: Text('Mode sans data — empreinte OK. Cache affiché. File : $_fileAttente. Sync auto si data revient.', style: const TextStyle(color: KCColors.navyText))), Expanded(child: _listeUtilisateursCorps())]);
    return _listeUtilisateursCorps();
  }
  Widget _listeUtilisateursCorps() {
    if (_chargement) return const Center(child: CircularProgressIndicator());
    if (_erreur != null) return Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(_erreur!, style: const TextStyle(color: KCColors.danger))));
    if (_utilisateurs.isEmpty) {
      return const Center(child: Text('Aucun utilisateur pour le moment'));
    }
    final filtres = _utilisateurs.where((u) {
      if (_filtre == 'Actifs' && !u.enable) return false;
      if (_filtre == 'Bientot' && !(u.enable && u.days <= 3)) return false;
      if (_filtre == 'Expires' && !(u.days <= 0 || !u.enable)) return false;
      if (_recherche.isNotEmpty) {
        final q = _recherche.toLowerCase();
        if (!u.username.toLowerCase().contains(q) && !u.code.toLowerCase().contains(q)) return false;
      }
      return true;
    }).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: TextField(controller: _rechercheCtrl, onChanged: (v) => setState(() => _recherche = v.trim()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Nom ou code KC', border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)))))),
      SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: ['Tous', 'Actifs', 'Bientot', 'Expires'].map((f) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(f), selected: _filtre == f, onSelected: (_) => setState(() => _filtre = f)))).toList())),
      const SizedBox(height: 8),
      Expanded(child: filtres.isEmpty ? const Center(child: Text('Aucun client pour ce filtre')) : RefreshIndicator(onRefresh: _rafraichir, child: ListView.separated(padding: const EdgeInsets.all(16), itemCount: filtres.length, separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (context, i) => _carteUtilisateur(filtres[i])))),
    ]);
  }

  Widget _carteUtilisateur(UtilisateurShahan u) {
    final couleur = u.enable ? KCColors.green : KCColors.danger;
    final maxJours = _utilisateurs.fold<int>(1, (m, e) => e.days > m ? e.days : m);
    final partJours = (u.days / maxJours).clamp(0.0, 1.0);
    return Card(
      child: ListTile(
        leading: Icon(Icons.sim_card, color: couleur),
        title: Text(u.username),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Text(
          '${u.payloadHost.isNotEmpty ? "CONNECT ${u.payloadHost} - " : ""}${u.code.isNotEmpty ? "Code: ${u.code} - " : ""}${u.traffic} Go - ${u.days} j - ${u.multiuser} appareil(s) - ${u.enable ? "actif" : "revoque"}'), const SizedBox(height: 6), ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: partJours, minHeight: 6, backgroundColor: KCColors.greenDim, valueColor: AlwaysStoppedAnimation<Color>(u.days <= 3 ? KCColors.danger : KCColors.green))), const SizedBox(height: 4), Text('${u.days} j restants', style: TextStyle(fontSize: 12, color: u.days <= 3 ? KCColors.danger : KCColors.navyText)), ]),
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
                  final tr = double.tryParse(ctrlTraffic.text.trim().replaceAll(',', '.'));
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
