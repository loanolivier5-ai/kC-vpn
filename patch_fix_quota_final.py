import pathlib
# --- VPN : charger/sauver + cumuler ---
p = pathlib.Path("lib/services/vpn_service.dart")
t = p.read_text()
# 1. Methodes avant mettreAJourCompteurs
if "_sauverCumul" not in t or "Future<void> _chargerCumul" not in t:
    t = t.replace(
        "  void mettreAJourCompteurs(int deltaDown, int deltaUp)",
        "  Future<void> _chargerCumul() async { try { final pr = await SharedPreferences.getInstance(); octetsDownCumule = pr.getInt('kc_cumul_down_$_userCumul') ?? 0; octetsUpCumule = pr.getInt('kc_cumul_up_$_userCumul') ?? 0; } catch (_) {} }\n  Future<void> _sauverCumul() async { try { final pr = await SharedPreferences.getInstance(); await pr.setInt('kc_cumul_down_$_userCumul', octetsDownCumule); await pr.setInt('kc_cumul_up_$_userCumul', octetsUpCumule); } catch (_) {} }\n  void mettreAJourCompteurs(int deltaDown, int deltaUp)",
        1)
# 2. Cumuler dans les 2 endroits de mesure
t = t.replace("octetsDownAujourdhui += deltaDown;", "octetsDownAujourdhui += deltaDown; octetsDownCumule += deltaDown;", 1)
t = t.replace("octetsUpAujourdhui += deltaUp;", "octetsUpAujourdhui += deltaUp; octetsUpCumule += deltaUp; _sauverCumul();", 1)
t = t.replace("octetsUpAujourdhui += dTx;", "octetsUpAujourdhui += dTx; octetsUpCumule += dTx;", 1)
t = t.replace("octetsDownAujourdhui += dRx;", "octetsDownAujourdhui += dRx; octetsDownCumule += dRx; _sauverCumul();", 1)
p.write_text(t)
print("vpn OK:", "_sauverCumul" in t and "octetsDownCumule += deltaDown" in t and "octetsDownCumule += dRx" in t)
# --- ACCUEIL : forfait = cumul, pas aujourd'hui ---
q = pathlib.Path("lib/screens/accueil_screen.dart")
lines = q.read_text().splitlines()
# remplace 213-216 (index 212-215)
start = next(i for i,l in enumerate(lines) if "final restantGo = compte?.trafficGo" in l)
end = next(i for i,l in enumerate(lines) if "final part = restantGo" in l)
lines[start:end+1] = [
    "    final totalGo = compte?.trafficGo ?? 0;",
    "    final consommeGo = (vpn.totalGoCumule).clamp(0, totalGo > 0 ? totalGo : 1);",
    "    final restantGo = (totalGo - consommeGo).clamp(0, totalGo > 0 ? totalGo : 0);",
    "    final part = totalGo > 0 ? (restantGo / totalGo).clamp(0.0, 1.0) : 1.0;",
]
t2 = "\n".join(lines) + "\n"
t2 = t2.replace("Text('${(compte?.trafficGo ?? 0).toStringAsFixed(1)} Go restants'", "Text('${restantGo.toStringAsFixed(1)} Go restants'", 1)
q.write_text(t2)
print("accueil OK:", "totalGoCumule" in t2 and "restantGo.toStringAsFixed(1)} Go restants" in t2)
