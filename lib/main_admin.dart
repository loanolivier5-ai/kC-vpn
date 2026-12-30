import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'services/vpn_service.dart';
import 'services/utilisateur_service.dart';
import 'admin/admin_home_screen.dart';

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

class KCVpnAdminApp extends StatelessWidget {
  const KCVpnAdminApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KC-VPN Admin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: const AdminHomeScreen(),
    );
  }
}
