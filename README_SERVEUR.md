# KC-vpn — Backend ShaHaN (SSH)

Panel : ShaHaN, comptes SSH Linux sur un VPS Ubuntu. Pas de WireGuard,
pas de Xray/VLESS/Trojan — tout passe par SSH classique.

## Déjà en place (ne pas toucher)
- VPS Ubuntu, Apache 2.4.52, port 2080
- Panel web admin : http://TON-IP-DU-VPS:2080/p/admin/
- API Admin : http://TON-IP-DU-VPS:2080/p/admin-api/index.php
  (login / list / create / revoke / unrevoke / logout)
- Base MySQL `ShaHaN`, table `users`
  (id, username, password, traffic, multiuser, days, enable)

## À déployer : l'API Client

Fichier fourni : `server/client-api/index.php`

```bash
# Sur le VPS :
mkdir -p /var/www/html/p/client-api
# Copie le contenu de server/client-api/index.php dans ce fichier :
nano /var/www/html/p/client-api/index.php
# Remplace DB_USER / DB_PASS par les vrais identifiants MySQL
# (les mêmes que ceux utilisés par admin-api/index.php).
# Remplace aussi TON-IP-DU-VPS par l'IP réelle du serveur.

chown -R www-data:www-data /var/www/html/p/client-api
chmod -R 755 /var/www/html/p/client-api

# Test rapide :
curl -X POST "http://127.0.0.1:2080/p/client-api/index.php?act=login" \
     -d "username=kcuser1" -d "password=kcusr1234"
```

Réponse attendue si le compte est actif :
```json
{"ok":true,"username":"kcuser1","traffic":5,"days":3,
 "ssh":{"host":"TON-IP-DU-VPS","port":22,"username":"kcuser1","password":"kcusr1234"}}
```

## Côté appli Flutter

- `lib/services/client_api_service.dart` appelle cette API pour l'écran
  Accueil (login utilisateur final).
- `lib/services/admin_api_service.dart` appelle l'API Admin existante
  pour l'écran Admin > Utilisateurs (login / list / create / revoke /
  unrevoke) — cette API n'a pas été modifiée.
- `lib/services/vpn_service.dart` établit un vrai tunnel SSH (librairie
  `dartssh2`) et ouvre un proxy SOCKS5 local (`ssh -D`, port 1080).

## Limite connue : proxy local, pas encore un VPN système

Le tunnel SSH fonctionne réellement, mais aujourd'hui il n'ouvre qu'un
proxy SOCKS5 local sur le téléphone (127.0.0.1:1080). Pour que TOUT le
trafic de toutes les apps du téléphone passe automatiquement par ce
tunnel (comme un vrai VPN), il faut en plus un module natif Android
(`VpnService` + pont vers ce proxy, type tun2socks). Ce module est un
développement séparé, pas inclus dans ce commit.

De même, les compteurs de vitesse/trafic (`vitesseDownKoS`, etc.) sont à
0 pour l'instant : la librairie SSH utilisée n'expose pas de compteur
d'octets par connexion SOCKS5. Une vraie mesure demandera soit ce module
natif, soit une remontée des compteurs réseau du VPS côté serveur.
