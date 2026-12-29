/// Un forfait KC-vpn : volume de data, durée, prix.
/// Les prix de départ sont ceux de NKC (non modifiés), mais restent
/// éditables depuis l'admin sans recompiler (voir AdminConfigService).
class Forfait {
  final String id;
  final String nom;
  final double volumeGo; // en Go, 0 = illimité
  final int dureeJours;
  final int prixFcfa; // 0 = gratuit
  final String? badge;
  final bool uneSeuleFoisParAppareil;

  const Forfait({
    required this.id,
    required this.nom,
    required this.volumeGo,
    required this.dureeJours,
    required this.prixFcfa,
    this.badge,
    this.uneSeuleFoisParAppareil = false,
  });

  bool get illimite => volumeGo == 0 && dureeJours > 0 && prixFcfa > 0 && id == 'kc_illimite';

  Forfait copyWith({int? prixFcfa}) => Forfait(
        id: id,
        nom: nom,
        volumeGo: volumeGo,
        dureeJours: dureeJours,
        prixFcfa: prixFcfa ?? this.prixFcfa,
        badge: badge,
        uneSeuleFoisParAppareil: uneSeuleFoisParAppareil,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'volumeGo': volumeGo,
        'dureeJours': dureeJours,
        'prixFcfa': prixFcfa,
        'badge': badge,
        'uneSeuleFoisParAppareil': uneSeuleFoisParAppareil,
      };

  factory Forfait.fromJson(Map<String, dynamic> j) => Forfait(
        id: j['id'],
        nom: j['nom'],
        volumeGo: (j['volumeGo'] as num).toDouble(),
        dureeJours: j['dureeJours'],
        prixFcfa: j['prixFcfa'],
        badge: j['badge'],
        uneSeuleFoisParAppareil: j['uneSeuleFoisParAppareil'] ?? false,
      );
}

/// Liste de départ : prix NKC gardés, nom KC.
/// Modifiable depuis l'admin (AdminConfigService) sans recompiler l'appli.
final List<Forfait> forfaitsParDefaut = [
  const Forfait(
    id: 'kc_best_seller_5go',
    nom: 'KC BEST SELLER 5 Go',
    volumeGo: 5,
    dureeJours: 3,
    prixFcfa: 500,
    badge: 'BEST SELLER',
  ),
  const Forfait(
    id: 'kc_test_1go',
    nom: 'KC TEST 1 Go OFFERT',
    volumeGo: 1,
    dureeJours: 1,
    prixFcfa: 0,
    badge: '1 seule fois par appareil',
    uneSeuleFoisParAppareil: true,
  ),
  const Forfait(
    id: 'kc_flash_1go',
    nom: 'KC FLASH 1 Go',
    volumeGo: 1,
    dureeJours: 1,
    prixFcfa: 100,
  ),
  const Forfait(
    id: 'kc_flash_3go',
    nom: 'KC FLASH 3 Go',
    volumeGo: 3,
    dureeJours: 3,
    prixFcfa: 300,
  ),
  const Forfait(
    id: 'kc_semaine_5go',
    nom: 'KC SEMAINE 5 Go',
    volumeGo: 5,
    dureeJours: 7,
    prixFcfa: 500,
  ),
  const Forfait(
    id: 'kc_semaine_plus_10go',
    nom: 'KC SEMAINE + 10 Go',
    volumeGo: 10,
    dureeJours: 7,
    prixFcfa: 900,
  ),
  const Forfait(
    id: 'kc_mois_15go',
    nom: 'KC MOIS 15 Go',
    volumeGo: 15,
    dureeJours: 30,
    prixFcfa: 2000,
  ),
  const Forfait(
    id: 'kc_mois_30go',
    nom: 'KC MOIS 30 Go',
    volumeGo: 30,
    dureeJours: 30,
    prixFcfa: 3800,
  ),
  const Forfait(
    id: 'kc_mois_60go',
    nom: 'KC MOIS 60 Go',
    volumeGo: 60,
    dureeJours: 30,
    prixFcfa: 5300,
  ),
  const Forfait(
    id: 'kc_mois_100go',
    nom: 'KC MOIS 100 Go',
    volumeGo: 100,
    dureeJours: 30,
    prixFcfa: 8500,
  ),
  const Forfait(
    id: 'kc_illimite',
    nom: 'KC ILLIMITÉ',
    volumeGo: 0,
    dureeJours: 30,
    prixFcfa: 12000,
  ),
];
