import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'services/vpn_service.dart';
import 'services/utilisateur_service.dart';
import 'admin/admin_home_screen.dart';
import 'l10n/traductions.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => VpnService()),
        ChangeNotifierProvider(create: (_) => UtilisateurService()),
      ],
      child: const KCVpnAdminApp(),
    ),
  );
}

class KCVpnAdminApp extends StatefulWidget {
  const KCVpnAdminApp({super.key});
  @override
  State<KCVpnAdminApp> createState() => _KCVpnAdminAppState();
}

class _KCVpnAdminAppState extends State<KCVpnAdminApp> {
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      final lg = prefs.getString('kc_langue');
      if (lg != null && lg.isNotEmpty) Tr.langue = lg;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: Tr.langueNotifier,
      builder: (context, _, __) {
        return MaterialApp(
          title: 'KC-VPN Admin',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.dark,
          home: const AdminHomeScreen(),
        );
      },
    );
  }
}
