import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'admin_api_service.dart';

/// Cache offline admin + file sync.
/// Meme sans data, l'admin voit la derniere liste connue.
/// Toute modif sans reseau part dans sync_queue et part des que le payload passe.
class AdminCacheService {
  static const _cleCache = 'kc_admin_cache_users';
  static const _cleSync = 'kc_admin_sync_queue';
  static const _cleDernierSync = 'kc_admin_dernier_sync';

  Future<void> sauverCache(List<UtilisateurShahan> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cleCache, jsonEncode(users.map((u) => {
      'id': u.id, 'username': u.username, 'traffic': u.traffic,
      'multiuser': u.multiuser, 'days': u.days, 'enable': u.enable,
      'code': u.code, 'payload_host': u.payloadHost,
      'payload_template': u.payloadTemplate,
    }).toList()));
    await prefs.setString(_cleDernierSync, DateTime.now().toIso8601String());
  }

  Future<List<UtilisateurShahan>> lireCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cleCache);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => UtilisateurShahan.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) { return []; }
  }

  Future<String?> dernierSync() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cleDernierSync);
  }

  Future<void> ajouterFile(Map<String, dynamic> action) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cleSync) ?? '[]';
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    list.add({...action, 'at': DateTime.now().toIso8601String()});
    await prefs.setString(_cleSync, jsonEncode(list));
  }

  Future<List<Map<String, dynamic>>> lireFile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cleSync) ?? '[]';
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> viderFile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cleSync, '[]');
  }
}
