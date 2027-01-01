import pathlib, re
p = pathlib.Path("lib/services/vpn_service.dart")
t = p.read_text()
# 1. Champs cumules + cle par compte
t = t.replace(
  "  int octetsDownAujourdhui = 0;\n  int octetsUpAujourdhui = 0;",
  "  int octetsDownAujourdhui = 0;\n  int octetsUpAujourdhui = 0;\n  int octetsDownCumule = 0;\n  int octetsUpCumule = 0;\n  String _userCumul = 'defaut';",
  1)
# 2. Charger le cumul quand on se connecte : on accroche a connecter()
# On insere apres la signature de connecter, si elle existe
m = re.search(r"(Future<void> connecter\(IdentifiantsSsh [a-zA-Z_]+\) async \{)", t)
if m:
    t = t.replace(m.group(1), m.group(1) + "\n    _userCumul = identifiants.username;\n    await _chargerCumul();", 1)
    print("hook connecter OK")
else:
    print("HOOK connecter NON TROUVE - envoie-moi: grep -n 'Future.*connecter' lib/services/vpn_service.dart")
# 3. Methodes charger / sauver + cumul dans mettreAJourCompteurs
t = t.replace(
  "  void mettreAJourCompteurs(int deltaDown, int deltaUp) {    if (!estConnecte) return;                                octetsDownAujourdhui += deltaDown;                       octetsUpAujourdhui += deltaUp;                           notifyListeners();",
  "  Future<void> _chargerCumul() async { try { final pr = await SharedPreferences.getInstance(); octetsDownCumule = pr.getInt('kc_cumul_down_$_userCumul') ?? 0; octetsUpCumule = pr.getInt('kc_cumul_up_$_userCumul') ?? 0; } catch (_) {} }\n  Future<void> _sauverCumul() async { try { final pr = await SharedPreferences.getInstance(); await pr.setInt('kc_cumul_down_$_userCumul', octetsDownCumule); await pr.setInt('kc_cumul_up_$_userCumul', octetsUpCumule); } catch (_) {} }\n  void mettreAJourCompteurs(int deltaDown, int deltaUp) {    if (!estConnecte) return;                                octetsDownAujourdhui += deltaDown;                       octetsUpAujourdhui += deltaUp; octetsDownCumule += deltaDown; octetsUpCumule += deltaUp; _sauverCumul();                           notifyListeners();",
  1)
# 4. Cumul aussi dans la boucle stats (la vraie mesure)
t = t.replace(
  "                           octetsUpAujourdhui += dTx;                               octetsDownAujourdhui += dRx;",
  "                           octetsUpAujourdhui += dTx;                               octetsDownAujourdhui += dRx; octetsUpCumule += dTx; octetsDownCumule += dRx; _sauverCumul();",
  1)
# 5. Getter cumule
t = t.replace(
  "  double get totalGoAujourdhui =>",
  "  double get totalGoCumule => (octetsDownCumule + octetsUpCumule) / (1024 * 1024 * 1024);\n  double get totalGoAujourdhui =>",
  1)
p.write_text(t)
print("vpn OK:", "totalGoCumule" in t and "_chargerCumul" in t)
# 6. Accueil : forfait payant = cumul, pas aujourd'hui
q = pathlib.Path("lib/screens/accueil_screen.dart")
a = q.read_text()
a = a.replace(
  "      final restantGo = compte?.trafficGo ?? 0;                // Part du forfait déjà consommée aujourd'hui, pour remplir l'anneau.                                             final consommeGo = (vpn.totalGoAujourdhui).clamp(0, restantGo > 0 ? restantGo : 1);",
  "      final totalGo = compte?.trafficGo ?? 0; // Total du forfait, jamais le restant\n      final consommeGo = (vpn.totalGoCumule).clamp(0, totalGo > 0 ? totalGo : 1); // Cumule depuis l'activation, persiste meme apres jours sans connexion\n      final restantGo = (totalGo - consommeGo).clamp(0, totalGo > 0 ? totalGo : 0);",
  1)
q.write_text(a)
print("accueil OK:", "totalGoCumule" in a and "Cumule depuis" in a)
