/// Valeurs métier KC-VPN - 1 seul endroit.
/// Aucun écran ne doit mettre 500, 13 ou le numéro WhatsApp en dur.
class AppConfig {
  static const double gratuitQuotaMoParJour = 500;
  static const int gratuitDureeJours = 13;
  static const String codeGratuit = 'KC-GRATUIT';
  static const String whatsappNumero = '237679682272';
  static const String whatsappMessageCommande = 'Bonjour, je veux commander un code KC-VPN';
  static String get whatsappUrl =>
      'https://wa.me/$whatsappNumero?text=${Uri.encodeComponent(whatsappMessageCommande)}';
  static String get whatsappAffichage => '+$whatsappNumero';
}
