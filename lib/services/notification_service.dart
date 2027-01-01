import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'notification_texts_service.dart';

class TextesNotifications {
  String connexion = 'Connecte a KC-VPN, profite de ton forfait sans bug';
  String seuil70 = 'Tu as deja utilise 70% de ton forfait, pense a le renouveler ou a passer a un volume superieur';
  String seuil90 = 'Attention, 90% de ton forfait est deja utilise';
  String expire = 'Ton forfait est epuise ou expire, renouvelle-le pour rester connecte';
}

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final TextesNotifications textes = TextesNotifications();
  final _textesService = NotificationTextsService();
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
        'KC-VPN - Forfait',
        channelDescription: 'Alertes de connexion et de consommation du forfait',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.show(idNotif, titre, corps, details);
  }

  Future<void> notifierConnexion() async {
    final t = await _textesService.charger(TypeNotifKC.connexion);
    await _envoyer(t.titre, t.message, 1);
  }

  Future<void> notifierDeconnexion() async {
    final t = await _textesService.charger(TypeNotifKC.deconnexion);
    await _envoyer(t.titre, t.message, 5);
  }

  Future<void> notifierMiseAJourDisponible() async {
    final t = await _textesService.charger(TypeNotifKC.majDisponible);
    await _envoyer(t.titre, t.message, 6);
  }

  Future<void> notifierInfoPromo() async {
    final t = await _textesService.charger(TypeNotifKC.infoPromo);
    await _envoyer(t.titre, t.message, 7);
  }

  Future<void> verifierSeuils(double pourcentUtilise) async {
    if (pourcentUtilise >= 100 && !_paliersDejaNotifies.contains(100)) {
      _paliersDejaNotifies.add(100);
      final t = await _textesService.charger(TypeNotifKC.quotaEpuise);
      await _envoyer(t.titre, t.message, 4);
    } else if (pourcentUtilise >= 90 && !_paliersDejaNotifies.contains(90)) {
      _paliersDejaNotifies.add(90);
      final t = await _textesService.charger(TypeNotifKC.quotaBas);
      await _envoyer(t.titre, t.message, 3);
    } else if (pourcentUtilise >= 70 && !_paliersDejaNotifies.contains(70)) {
      _paliersDejaNotifies.add(70);
      await _envoyer('KC-VPN', textes.seuil70, 2);
    }
  }

  void reinitialiserPaliers() => _paliersDejaNotifies.clear();
}
