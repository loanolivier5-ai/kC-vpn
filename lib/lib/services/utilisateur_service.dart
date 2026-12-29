import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/utilisateur.dart';
import '../models/forfait.dart';

/// Gère la liste des utilisateurs/tokens côté admin.
/// Stockage local pour commencer ; à remplacer par des appels à ton
/// backend (qui lui-même pilote wg-easy) une fois celui-ci en place —
/// voir README_SERVEUR.md.
class UtilisateurService extends ChangeNotifier {
  static const _clePrefs = 'kc_utilisateurs';
  final List<Utilisateur> utilisateurs = [];

  Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_clePrefs);
    utilisateurs.clear();
    if (data != null) {
      final liste = jsonDecode(data) as List;
      utilisateurs.addAll(liste.map((e) => Utilisateur.fromJson(e)));
    }
    notifyListeners();
  }

  Future<void> _sauvegarder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _clePrefs,
      jsonEncode(utilisateurs.map((u) => u.toJson()).toList()),
    );
  }

  String _genererToken() {
    const caracteres = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    String bloc() => List.generate(4, (_) => caracteres[rnd.nextInt(caracteres.length)]).join();
    return 'KC-${bloc()}-${bloc()}-${bloc()}';
  }

  /// Crée un utilisateur pour un forfait donné.
  /// En production : appeler ici l'API wg-easy pour créer le peer et
  /// stocker clePriveePeer / ipPeer renvoyées par le serveur.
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
}
