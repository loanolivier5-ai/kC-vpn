import 'package:shared_preferences/shared_preferences.dart';

/// Configuration serveur modifiable depuis l'admin, sans recompiler l'appli.
/// Panel ShaHaN : comptes SSH Linux sur le VPS (pas WireGuard, pas Xray).
class ConfigService {
  static const _clePrefHost = 'kc_server_host';
  static const _clePrefPortSsh = 'kc_server_port_ssh';
  static const _clePrefApiAdmin = 'kc_api_admin_url';
  static const _clePrefApiClient = 'kc_api_client_url';

  // Valeurs par défaut : à remplacer depuis la page
  // "Configuration Serveur" de l'admin, ou directement ici avec l'IP du VPS.
  static const String hostParDefaut = '77.216.224.147';
  static const int portSshParDefaut = 22;
  static const String apiAdminParDefaut = 'http://77.216.224.147:2080/p/admin-api/index.php';
  static const String apiClientParDefaut = 'http://77.216.224.147:2080/p/client-api/index.php';

  Future<String> getHost() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_clePrefHost) ?? hostParDefaut;
  }

  Future<int> getPortSsh() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_clePrefPortSsh) ?? portSshParDefaut;
  }

  Future<String> getApiAdminUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_clePrefApiAdmin) ?? apiAdminParDefaut;
  }

  Future<String> getApiClientUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_clePrefApiClient) ?? apiClientParDefaut;
  }

  /// Appelé depuis l'écran Admin > Configuration Serveur
  /// quand l'admin clique sur "Sauvegarder".
  Future<void> sauvegarderConfig({
    required String host,
    required int portSsh,
    required String apiAdminUrl,
    required String apiClientUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clePrefHost, host);
    await prefs.setInt(_clePrefPortSsh, portSsh);
    await prefs.setString(_clePrefApiAdmin, apiAdminUrl);
    await prefs.setString(_clePrefApiClient, apiClientUrl);
  }
}
