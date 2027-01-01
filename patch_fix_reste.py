import pathlib
# 1. Dernier toInt() hors-ligne
p = pathlib.Path("lib/admin/utilisateurs_screen.dart")
t = p.read_text()
t = t.replace("'traffic': forfaitChoisi.volumeGo.toInt(),", "'traffic': forfaitChoisi.volumeGo,", 1)
p.write_text(t)
print("creation OK:", "volumeGo.toInt()" not in t)
# 2. Localise la parenthese en trop dans dashboard
q = pathlib.Path("lib/admin/admin_dashboard_screen.dart")
lines = q.read_text().splitlines()
bal = 0
for i, l in enumerate(lines, 1):
    # ignore les ( ) dans les strings simples, approx
    bal += l.count('(') - l.count(')')
    if 55 <= i <= 105:
        print(f"{i:3} bal={bal:3} {l.strip()[:110]}")
print("balance finale:", bal)
