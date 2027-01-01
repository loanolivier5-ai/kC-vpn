import pathlib, re
# --- 1. DASHBOARD : reecrit le bloc erreur proprement ---
p = pathlib.Path("lib/admin/admin_dashboard_screen.dart")
lines = p.read_text().splitlines()
start = next(i for i,l in enumerate(lines) if "if (_erreur != null)" in l)
end = next(i for i,l in enumerate(lines) if "Ce qui demande" in l)
bloc = [
"            if (_erreur != null) ...[",
"              Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [",
"                Text('Session admin expiree. Va dans Clients pour te reconnecter, puis reviens ici.', style: const TextStyle(color: KCColors.warning)),",
"                Text(_erreur!, style: const TextStyle(color: KCColors.warning)),",
"                const SizedBox(height: 10),",
"                ElevatedButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UtilisateursScreen())), child: const Text('Se reconnecter en Admin')),",
"              ]))),",
"              const SizedBox(height: 16),",
"            ],",
]
lines = lines[:start] + bloc + lines[end:]
t = "\n".join(lines) + "\n"
# totalTraffic en double
t = t.replace("final totalTraffic = _users.fold<int>(0, (s, u) => s + u.traffic);", "final totalTraffic = _users.fold<double>(0, (s, u) => s + u.traffic);", 1)
t = t.replace("'$totalTraffic Go'", "'${totalTraffic % 1 == 0 ? totalTraffic.toInt() : totalTraffic} Go'", 1)
p.write_text(t)
print("dashboard OK:", "Se reconnecter en Admin" in t)
# --- 2. TRAFIC double dans admin_api ---
q = pathlib.Path("lib/services/admin_api_service.dart")
a = q.read_text()
a = a.replace("final int traffic;", "final double traffic;", 1)
a = a.replace("static int _toInt(dynamic v) { if (v is num) return v.toInt(); if (v is String) return int.tryParse(v) ?? 0; return 0; }",
  "static int _toInt(dynamic v) { if (v is num) return v.toInt(); if (v is String) return int.tryParse(v) ?? 0; return 0; }\n  static double _toDouble(dynamic v) { if (v is num) return v.toDouble(); if (v is String) return double.tryParse(v.replaceAll(',', '.')) ?? 0; return 0; }", 1)
a = a.replace("traffic: _toInt(j['traffic']),", "traffic: _toDouble(j['traffic']),", 1)
a = a.replace("required int traffic, required int multiuser", "required double traffic, required int multiuser", 1)  # creerAvecCode
a = a.replace("Future<int> creer({required String username, required String password, required int traffic,", "Future<int> creer({required String username, required String password, required double traffic,", 1)
a = a.replace("Future<void> modifierTraffic(int id, int traffic)", "Future<void> modifierTraffic(int id, double traffic)", 1)
q.write_text(a)
print("api OK:", "final double traffic" in a and "_toDouble" in a and "modifierTraffic(int id, double traffic)" in a)
# --- 3. TRAFIC double dans utilisateurs_screen : modifier + creation ---
r = pathlib.Path("lib/admin/utilisateurs_screen.dart")
u = r.read_text()
# modifier : 0,5 -> 0.5
u = u.replace("final tr = int.tryParse(ctrlTraffic.text.trim());", "final tr = double.tryParse(ctrlTraffic.text.trim().replaceAll(',', '.'));", 1)
# creation : cherche le tryParse traffic dans _creerUtilisateur, s'il existe
# on remplace tous les int.tryParse sur ctrlTraffic / traffic de creation par double, en gardant multiuser/days en int
u = re.sub(r"int\.tryParse\(([^)]*traffic[^)]*)\)", r"double.tryParse(\1.replaceAll(',', '.'))", u)
# champ creation : si le code de creation utilise int pour traffic, il passera maintenant un double, OK car creerAvecCode est en double
r.write_text(u)
print("clients OK:", "double.tryParse(ctrlTraffic" in u)
