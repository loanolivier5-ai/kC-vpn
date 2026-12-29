# KC-vpn — Mise en place du serveur WireGuard

## 1. Installer wg-easy sur ton VPS

```bash
docker run -d \
  --name kc-wg-easy \
  -e WG_HOST=vpn.mondomaine.com \
  -e PASSWORD=TON_MOT_DE_PASSE_ADMIN \
  -v ~/.wg-easy:/etc/wireguard \
  -p 51820:51820/udp \
  -p 51821:51821/tcp \
  --cap-add=NET_ADMIN \
  --cap-add=SYS_MODULE \
  --sysctl="net.ipv4.conf.all.src_valid_mark=1" \
  --restart unless-stopped \
  weejewel/wg-easy
```

- `WG_HOST` = host/domaine de TON serveur (celui que tu rentreras aussi
  dans l'admin KC-vpn, section Configuration Serveur).
- Port WireGuard par défaut : `51820/udp` (modifiable dans l'admin).
- Interface web d'admin wg-easy : `http://TON_IP:51821` (à protéger par
  un reverse proxy + mot de passe fort, ne pas l'exposer publiquement
  sans protection).

## 2. Lier wg-easy aux tokens KC-vpn

Quand l'admin KC-vpn crée un utilisateur (token + durée + quota) :

1. Appeler l'API de wg-easy pour créer un nouveau peer.
2. Récupérer : clé privée du peer, IP interne attribuée, clé publique du
   serveur.
3. Stocker ces 3 valeurs associées au token (backend KC-vpn), pour que
   `VpnService.connecter()` les récupère au moment du CONNECT.
4. Quand le quota ou la durée expire, désactiver le peer dans wg-easy.

## 3. Configuration Serveur dans l'admin KC-vpn

Les champs suivants sont modifiables sans recompiler l'appli
(`lib/services/config_service.dart`) :

- Host (domaine ou IP de ton serveur)
- Port WireGuard
- URL de l'API admin (ton backend qui fait le pont avec wg-easy)

## Important

Ce montage est un VPN WireGuard classique : chaque utilisateur consomme
sa propre data auprès de son opérateur, comme n'importe quel VPN. Il n'y
a pas de "host full rated" ni de payload SSH pour contourner la
facturation data — ce point n'a pas été intégré au projet.
