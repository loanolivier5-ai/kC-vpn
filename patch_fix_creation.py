import pathlib
p = pathlib.Path("lib/admin/utilisateurs_screen.dart")
t = p.read_text()
# 1. Creation : ne plus tronquer 0.5 -> 0
t = t.replace("traffic: forfaitChoisi.volumeGo.toInt(),", "traffic: forfaitChoisi.volumeGo,", 2)
# 2. File hors-ligne : item['traffic'] peut etre int en JSON, on le convertit en double
t = t.replace("traffic: item['traffic'],", "traffic: (item['traffic'] as num).toDouble(),", 1)
p.write_text(t)
print("creation OK:", "volumeGo.toInt()" not in t)
print("offline OK:", "(item['traffic'] as num).toDouble()" in t)
