import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/utilisateur.dart';
import '../models/forfait.dart';

/// Gère la liste des utilisateurs/tokens côté admin.
/// V2 : parrainage temps réel + anti-fraude + getters pour main_user.dart
class UtilisateurService extends ChangeNotifier {
  static const _clePrefs = 'kc_utilisateurs';
  static const _cleParrains = 'kc_nombre_parrains';
  static const _cleBonusReclame = 'kc_bonus_parrainage_reclame';
  final List<Utilisateur> utilisateurs = [];

  // --- Getters utilisés par main_user.dart (Gemini) ---
  // Token de l'utilisateur connecté (1er utilisateur actif, sinon 1er)
  String? get tokenActif {
    if (utilisateurs.isEmpty) return null;
    try {
      return utilisateurs.firstWhere((u) => u.actif).token;
    } catch (_) {
      return utilisateurs.first.token;
    }
  }

  // Alias pour compatibilité
  String? get codeActivation => tokenActif;

  // Compteur parrainage réel (jamais en dur)
  int _nombreParrains = 0;
  int get nombreParrains => _nombreParrains;
  int get nombreParrainsReel => _nombreParrains;

  // Bonus +1 Go déjà réclamé ? (anti double réclamation locale)
  bool _bonusReclame = false;
  bool get bonusParrainageReclame => _bonusReclame;
  bool get bonusAtteint => _nombreParrains >= 5;

  Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_clePrefs);
    utilisateurs.clear();
    if (data != null) {
      final liste = jsonDecode(data) as List;
      utilisateurs.addAll(liste.map((e) => Utilisateur.fromJson(e)));
    }
    _nombreParrains = prefs.getInt(_cleParrains) ?? 0;
    _bonusReclame = prefs.getBool(_cleBonusReclame) ?? false;
    notifyListeners();
  }

  Future<void> _sauvegarder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _clePrefs,
      jsonEncode(utilisateurs.map((u) => u.toJson()).toList()),
    );
    await prefs.setInt(_cleParrains, _nombreParrains);
    await prefs.setBool(_cleBonusReclame, _bonusReclame);
  }

  String _genererToken() {
    const caracteres = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    String bloc() => List.generate(4, (_) => caracteres[rnd.nextInt(caracteres.length)]).join();
    return 'KC-${bloc()}-${bloc()}-${bloc()}';
  }

  Future<Utilisateur> creerUtilisateur(Forfait forfait) async {
    final maintenant = DateTime.now();
    final utilisateur = Utilisateur(
      token: _genererToken(),
      forfaitId: forfait.id,
      dateExpiration: maintenant.add(Duration(days: forfait.dureeJours)),
      quotaGo: forfait.volumeGo,
    );
    utilisateurs.add(utilisateur);
    await _sauvegarder();
    notifyListeners();
    return utilisateur;
  }

  Future<void> desactiverUtilisateur(String token) async {
    final u = utilisateurs.firstWhere((u) => u.token == token);
    u.actif = false;
    await _sauvegarder();
    notifyListeners();
  }

  Future<void> supprimerUtilisateur(String token) async {
    utilisateurs.removeWhere((u) => u.token == token);
    await _sauvegarder();
    notifyListeners();
  }

  Future<void> ajouterConsommation(String token, double goConsommes) async {
    final u = utilisateurs.firstWhere((u) => u.token == token);
    u.quotaUtiliseGo += goConsommes;
    await _sauvegarder();
    notifyListeners();
  }

  // --- Parrainage temps réel V2 ---
  // À appeler quand le serveur confirme un nouveau parrainé.
  // En production : ce compteur doit venir du serveur (transaction atomique + UNIQUE device_hash).
  Future<void> setNombreParrains(int nouveauNombre) async {
    _nombreParrains = nouveauNombre;
    await _sauvegarder();
    notifyListeners();
  }

  Future<void> incrementerParrain() async {
    _nombreParrains++;
    await _sauvegarder();
    notifyListeners();
  }

  // Réclamation +1 Go : 1 seule fois, bloquée si déjà réclamé.
  // Le vrai blocage anti-fraude est côté serveur (UNIQUE device_hash).
  Future<bool> reclamerBonusParrainage() async {
    if (!bonusAtteint) return false;
    if (_bonusReclame) return false;
    _bonusReclame = true;
    final token = tokenActif;
    if (token != null) {
      try {
        final u = utilisateurs.firstWhere((u) => u.token == token);
        u.quotaGo += 1;
      } catch (_) {}
    }
    await _sauvegarder();
    notifyListeners();
    return true;
  }
}
