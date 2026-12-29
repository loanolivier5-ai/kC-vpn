import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Textes des notifications, modifiables depuis l'admin (chargés en
/// pratique depuis le backend ; valeurs par défaut ci-dessous).
class TextesNotifications {
  String connexion = 'Connecté à KC-vpn, profite de ton forfait sans bug';
  String seuil70 =
      'Tu as déjà utilisé 70% de ton forfait, pense à le renouveler ou à passer à un volume supérieur';
  String seuil90 = 'Attention, 90% de ton forfait est déjà utilisé';
  String expire = 'Ton forfait est épuisé ou expiré, renouvelle-le pour rester connecté';
}

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final TextesNotifications textes = TextesNotifications();

  // Pour ne déclencher chaque palier qu'une seule fois par cycle de forfait.
  final Set<int> _paliersDejaNotifies = {};

  Future<void> initialiser() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);
  }

  Future<void> _envoyer(String titre, String corps, int idNotif) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'kc_vpn_quota',
        'KC-vpn - Forfait',
        channelDescription: 'Alertes de connexion et de consommation du forfait',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.show(idNotif, titre, corps, details);
  }

  Future<void> notifierConnexion() =>
      _envoyer('KC-vpn', textes.connexion, 1);

  /// À appeler après chaque mise à jour de la consommation.
  /// [pourcentUtilise] entre 0 et 100+.
  Future<void> verifierSeuils(double pourcentUtilise) async {
    if (pourcentUtilise >= 100 && !_paliersDejaNotifies.contains(100)) {
      _paliersDejaNotifies.add(100);
      await _envoyer('KC-vpn', textes.expire, 4);
    } else if (pourcentUtilise >= 90 && !_paliersDejaNotifies.contains(90)) {
      _paliersDejaNotifies.add(90);
      await _envoyer('KC-vpn', textes.seuil90, 3);
    } else if (pourcentUtilise >= 70 && !_paliersDejaNotifies.contains(70)) {
      _paliersDejaNotifies.add(70);
      await _envoyer('KC-vpn', textes.seuil70, 2);
    }
  }

  /// À appeler à chaque renouvellement/achat de forfait.
  void reinitialiserPaliers() => _paliersDejaNotifies.clear();
}
