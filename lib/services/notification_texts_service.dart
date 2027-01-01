import 'package:shared_preferences/shared_preferences.dart';
enum TypeNotifKC { connexion, deconnexion, quotaBas, quotaEpuise, majDisponible, infoPromo }
extension TypeNotifKCLabel on TypeNotifKC {
  String get cle => switch (this) {
        TypeNotifKC.connexion => 'connexion',
        TypeNotifKC.deconnexion => 'deconnexion',
        TypeNotifKC.quotaBas => 'quota_bas',
        TypeNotifKC.quotaEpuise => 'quota_epuise',
        TypeNotifKC.majDisponible => 'maj_disponible',
        TypeNotifKC.infoPromo => 'info_promo',
      };
  String get libelle => switch (this) {
        TypeNotifKC.connexion => 'Connexion reussie',
        TypeNotifKC.deconnexion => 'Deconnexion',
        TypeNotifKC.quotaBas => 'Quota presque epuise',
        TypeNotifKC.quotaEpuise => 'Quota epuise',
        TypeNotifKC.majDisponible => 'Mise a jour disponible',
        TypeNotifKC.infoPromo => 'Info / Promo',
      };
}
class TemplateNotif { String titre; String message; TemplateNotif(this.titre, this.message); }
class NotificationTextsService {
  static const _prefixe = 'kc_notif_tpl_';
  static final Map<TypeNotifKC, TemplateNotif> _defauts = {
    TypeNotifKC.connexion: TemplateNotif('KC-VPN', 'Connecte a KC-VPN, profite de ta connexion en toute securite.'),
    TypeNotifKC.deconnexion: TemplateNotif('KC-VPN', 'Connexion coupee. Touche l appli pour te reconnecter.'),
    TypeNotifKC.quotaBas: TemplateNotif('KC-VPN', 'Il te reste 50 Mo sur ton forfait, pense a le renouveler.'),
    TypeNotifKC.quotaEpuise: TemplateNotif('KC-VPN', 'Ton forfait est termine. Active un nouveau forfait pour continuer.'),
    TypeNotifKC.majDisponible: TemplateNotif('KC-VPN', 'Une mise a jour KC-VPN est disponible.'),
    TypeNotifKC.infoPromo: TemplateNotif('KC-VPN', 'Une offre speciale est disponible en ce moment.'),
  };
  Future<Map<TypeNotifKC, TemplateNotif>> chargerTous() async {
    final prefs = await SharedPreferences.getInstance();
    final resultat = <TypeNotifKC, TemplateNotif>{};
    for (final type in TypeNotifKC.values) {
      resultat[type] = TemplateNotif(prefs.getString('$_prefixe${type.cle}_titre') ?? _defauts[type]!.titre, prefs.getString('$_prefixe${type.cle}_message') ?? _defauts[type]!.message);
    }
    return resultat;
  }
  Future<TemplateNotif> charger(TypeNotifKC type) async => (await chargerTous())[type]!;
  Future<void> enregistrer(TypeNotifKC type, String titre, String message) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefixe${type.cle}_titre', titre);
    await prefs.setString('$_prefixe${type.cle}_message', message);
  }
}
