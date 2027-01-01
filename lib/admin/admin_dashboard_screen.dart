import 'package:flutter/material.dart';
import '../services/admin_api_service.dart';
import '../services/admin_cache_service.dart';
import 'utilisateurs_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _api = AdminApiService();
  final _cache = AdminCacheService();
  List<UtilisateurShahan> _users = [];
  String _syncInfo = 'Jamais sync';
  bool _chargement = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _chargerCachePuisSync();
  }

  Future<void> _chargerCachePuisSync() async {
    final cache = await _cache.lireCache();
    final dernier = await _cache.dernierSync();
    if (mounted) setState(() {
      _users = cache;
      if (dernier != null) _syncInfo = 'Dernier sync : ${DateTime.tryParse(dernier)?.toLocal().toString().substring(0, 16) ?? dernier} (cache)';
    });
    await _sync();
  }

  Future<void> _sync() async {
    if (_chargement) return;
    setState(() { _chargement = true; _erreur = null; });
    try {
      // Si l'admin n'est pas logue, list() va echouer -> on garde le cache, on affiche offline
      final fresh = await _api.list();
      await _cache.sauverCache(fresh);
      if (mounted) setState(() { _users = fresh; _syncInfo = 'Sync OK : ${DateTime.now().toString().substring(0, 16)}'; });
    } catch (e) {
      if (mounted) setState(() { _erreur = 'Offline - cache affiché : $e'; });
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final actifs = _users.where((u) => u.enable).length;
    final expires = _users.where((u) => u.days <= 3).toList();
    final totalTraffic = _users.fold<int>(0, (s, u) => s + u.traffic);
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard - Admin'), actions: [
        IconButton(icon: const Icon(Icons.sync), onPressed: _sync, tooltip: 'Sync maintenant'),
      ]),
      body: RefreshIndicator(
        onRefresh: _sync,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_erreur != null) Card(color: Colors.orange.shade100, child: Padding(padding: const EdgeInsets.all(12), child: Text(_erreur!))),
            Row(children: [
              Expanded(child: _carteChiffre('Utilisateurs', '${_users.length}', '${actifs} actifs', Icons.people, Colors.blue)),
              const SizedBox(width: 12),
              Expanded(child: _carteChiffre('Traffic total', '$totalTraffic Go', 'Somme forfaits', Icons.cloud, Colors.green)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _carteChiffre('Expire < 3j', '${expires.length}', 'A renouveler vite', Icons.warning, Colors.red)),
              const SizedBox(width: 12),
              Expanded(child: _carteChiffre('Sync', _chargement ? '...' : 'OK', _syncInfo, Icons.sync, Colors.orange)),
            ]),
            const SizedBox(height: 20),
            const Text('Expire bientôt (< 3 jours)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            if (expires.isEmpty) const Card(child: ListTile(title: Text('Aucun compte qui expire bientôt'))),
            for (final u in expires) Card(child: ListTile(
              leading: const Icon(Icons.warning, color: Colors.red),
              title: Text(u.username),
              subtitle: Text('${u.days} j restants • ${u.traffic} Go • ${u.multiuser} appareil(s)'),
              trailing: TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UtilisateursScreen())), child: const Text('Voir')),
            )),
            const SizedBox(height: 20),
            ElevatedButton.icon(onPressed: _sync, icon: const Icon(Icons.sync), label: const Text('Sync maintenant via payload')),
            const SizedBox(height: 8),
            const Text('Offline-first : sans data, tu vois le dernier cache. Tes modifs partent dans la file et sync dès que yamo passe.', style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _carteChiffre(String titre, String valeur, String sous, IconData icone, Color couleur) {
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icone, color: couleur, size: 20), const SizedBox(width: 6), Text(titre, style: const TextStyle(fontWeight: FontWeight.bold))]),
      const SizedBox(height: 8),
      Text(valeur, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      Text(sous, style: const TextStyle(color: Colors.grey, fontSize: 12)),
    ])));
  }
}
