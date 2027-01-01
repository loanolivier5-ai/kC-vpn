import 'package:flutter/services.dart';

/// Pont vers le VPN système Android (KcVpnService, natif).
/// Nécessite que le module natif soit intégré (voir
/// native/android_vpn/README.md) : sans lui, ces appels échouent avec
/// une MissingPluginException — ce qui est normal tant que le module
/// NDK n'a pas été compilé et lié au projet.
class VpnNativeBridge {
  static const _canal = MethodChannel('kcvpn.native/vpn');

  /// Demande la permission VPN système (popup Android) puis démarre
  /// KcVpnService. Retourne false si l'utilisateur refuse la permission.
  Future<bool> demarrer({required int port}) async {
    final ok = await _canal.invokeMethod<bool>('demarrerVpn', {'port': port});
    return ok ?? false;
  }

  Future<bool> demanderExemptionBatterie() async { try { final ok = await _canal.invokeMethod<bool>('demanderExemptionBatterie'); return ok ?? false; } catch (_) { return false; } }
  Future<String> journal() async =>
      await _canal.invokeMethod<String>('journal') ?? '';

  Future<void> arreter() async {
    await _canal.invokeMethod('arreterVpn');
  }

  /// [tx_paquets, tx_octets, rx_paquets, rx_octets] — valeurs réelles
  /// renvoyées par hev_socks5_tunnel_stats() côté natif.
  Future<List<int>> stats() async {
    final resultat = await _canal.invokeMethod<List<Object?>>('stats');
    return (resultat ?? [0, 0, 0, 0]).map((e) => (e as int?) ?? 0).toList();
  }
}
