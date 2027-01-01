import 'package:flutter/material.dart';
import '../services/admin_api_service.dart';
import '../services/admin_cache_service.dart';
import '../theme/app_theme.dart';
import 'utilisateurs_screen.dart';
import 'rentabilite_screen.dart';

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
            if (_erreur != null) ...[ Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Session admin expiree. Va dans Clients pour te reconnecter, puis reviens ici.', style: const TextStyle(color: KCColors.warning)), const SizedBox(height: 10), ElevatedButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UtilisateursScreen())), child: const Text('Se reconnecter en Admin'))]))), const SizedBox(height: 16), ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(_erreur!, style: const TextStyle(color: KCColors.warning)),
                ),
              ),
              const SizedBox(height: 16),
            ],
            // Ce qui demande une action passe en premier.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('À renouveler', style: TextStyle(color: KCColors.textMuted, fontSize: 13)),
                  Text('${expires.length} client(s)',
                      style: TextStyle(
                        fontSize: 30, fontWeight: FontWeight.w700,
                        color: expires.isEmpty ? KCColors.green : KCColors.warning,
                      )),
                  Text('Expiration dans moins de 3 jours', style: const TextStyle(color: KCColors.textMuted, fontSize: 12)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _carteChiffre('Clients actifs', '$actifs', Icons.people_outline)),
              const SizedBox(width: 12),
              Expanded(child: _carteChiffre('Trafic total', '$totalTraffic Go', Icons.cloud_outlined)),
            ]),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [
                    Icon(Icons.sync, size: 18, color: _chargement ? KCColors.textMuted : KCColors.green),
                    const SizedBox(width: 8),
                    Text(_chargement ? 'Synchro…' : (_erreur != null ? 'Synchro echouee - reconnecte-toi' : 'Synchro OK')), style: const TextStyle(fontWeight: FontWeight.w600)),
                  ]),
                  Text(_syncInfo, style: const TextStyle(color: KCColors.textMuted, fontSize: 12)),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            const Text('À traiter', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 10),
            if (expires.isEmpty) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text('Aucun compte qui expire bientôt', style: TextStyle(color: KCColors.textMuted)))),
            for (final u in expires) Card(
              child: ListTile(
                leading: const Icon(Icons.warning_amber_rounded, color: KCColors.warning),
                title: Text(u.username),
                subtitle: Text('${u.days} j restants • ${u.traffic} Go • ${u.multiuser} appareil(s)', style: const TextStyle(color: KCColors.textMuted)),
                trailing: OutlinedButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UtilisateursScreen())), child: const Text('Renouveler')),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: _sync, icon: const Icon(Icons.sync), label: const Text('Synchroniser maintenant'))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UtilisateursScreen())), icon: const Icon(Icons.people_outline, size: 18), label: const Text('Tous les clients'))),
              const SizedBox(width: 12),
              Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RentabiliteScreen())), icon: const Icon(Icons.trending_up, size: 18), label: const Text('Rentabilite'))),
            ]),
            const SizedBox(height: 8),
            Text('Hors ligne, les modifications partent dans une file et se synchronisent dès que les données reviennent.', style: TextStyle(color: KCColors.textMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _carteChiffre(String titre, String valeur, IconData icone) {
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icone, color: KCColors.textMuted, size: 18), const SizedBox(width: 6), Text(titre, style: const TextStyle(color: KCColors.textMuted, fontSize: 13))]),
      const SizedBox(height: 8),
      Text(valeur, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
    ])));
  }
}
