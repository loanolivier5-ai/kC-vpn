/// Un utilisateur KC-vpn identifié par son token unique.
class Utilisateur {
  final String token; // ex: KC-4F2A-9B01-...
  final String forfaitId;
  final DateTime dateExpiration;
  final double quotaGo; // 0 = illimité
  double quotaUtiliseGo;
  bool actif;

  // Infos liées au peer WireGuard (créées via wg-easy à la génération du token)
  String? clePriveePeer;
  String? ipPeer;

  Utilisateur({
    required this.token,
    required this.forfaitId,
    required this.dateExpiration,
    required this.quotaGo,
    this.quotaUtiliseGo = 0,
    this.actif = true,
    this.clePriveePeer,
    this.ipPeer,
  });

  double get pourcentUtilise =>
      quotaGo == 0 ? 0 : (quotaUtiliseGo / quotaGo) * 100;

  bool get expire => DateTime.now().isAfter(dateExpiration) || !actif;

  int get joursRestants =>
      dateExpiration.difference(DateTime.now()).inDays.clamp(0, 9999);

  double get goRestants => quotaGo == 0 ? 0 : (quotaGo - quotaUtiliseGo).clamp(0, quotaGo);

  Map<String, dynamic> toJson() => {
        'token': token,
        'forfaitId': forfaitId,
        'dateExpiration': dateExpiration.toIso8601String(),
        'quotaGo': quotaGo,
        'quotaUtiliseGo': quotaUtiliseGo,
        'actif': actif,
        'clePriveePeer': clePriveePeer,
        'ipPeer': ipPeer,
      };

  factory Utilisateur.fromJson(Map<String, dynamic> j) => Utilisateur(
        token: j['token'],
        forfaitId: j['forfaitId'],
        dateExpiration: DateTime.parse(j['dateExpiration']),
        quotaGo: (j['quotaGo'] as num).toDouble(),
        quotaUtiliseGo: (j['quotaUtiliseGo'] as num).toDouble(),
        actif: j['actif'] ?? true,
        clePriveePeer: j['clePriveePeer'],
        ipPeer: j['ipPeer'],
      );
}
