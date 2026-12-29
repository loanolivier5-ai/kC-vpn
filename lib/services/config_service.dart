import 'package:shared_preferences/shared_preferences.dart';

/// Configuration serveur modifiable depuis l'admin, sans recompiler l'appli.
/// Stockée en local (SharedPreferences) et synchronisée avec le backend
/// admin si une connexion est disponible.
class ConfigService {
  static const _clePrefHost = 'kc_server_host';
  static const _clePrefPortWg = 'kc_server_port_wg';
  static const _clePrefApiAdmin = 'kc_api_admin_url';

  // Valeurs par défaut : à remplacer depuis la page
  // "Configuration Serveur" de l'admin.
  static const String hostParDefaut = 'vpn.mondomaine.com';
  static const int portWireguardParDefaut = 51820;
  static const String apiAdminParDefaut = 'https://admin.mondomaine.com/api';

  Future<String> getHost() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_clePrefHost) ?? hostParDefaut;
  }

  Future<int> getPortWireguard() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_clePrefPortWg) ?? portWireguardParDefaut;
  }

  Future<String> getApiAdminUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_clePrefApiAdmin) ?? apiAdminParDefaut;
  }

  /// Appelé depuis l'écran Admin > Configuration Serveur
  /// quand l'admin clique sur "Sauvegarder".
  Future<void> sauvegarderConfig({
    required String host,
    required int portWireguard,
    required String apiAdminUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clePrefHost, host);
    await prefs.setInt(_clePrefPortWg, portWireguard);
    await prefs.setString(_clePrefApiAdmin, apiAdminUrl);
  }
}
