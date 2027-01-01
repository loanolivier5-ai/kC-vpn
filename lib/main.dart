import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/traductions.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'services/vpn_service.dart';
import 'services/utilisateur_service.dart';
import 'screens/accueil_screen.dart';
import 'screens/forfaits_screen.dart';
import 'screens/parametres_screen.dart';
import 'pages/journal_page.dart';
import 'admin/admin_home_screen.dart';

// Mettre à true uniquement dans le build destiné à l'admin
// (ex: flavor séparé). false = version client distribuée au public.
const bool estVersionAdmin = true;

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => VpnService()),
        ChangeNotifierProvider(create: (_) => UtilisateurService()),
      ],
      child: const KCVpnApp(),
    ),
  );
}

class KCVpnApp extends StatefulWidget {
  const KCVpnApp({super.key});

  @override
  State<KCVpnApp> createState() => _KCVpnAppState();
}

class _KCVpnAppState extends State<KCVpnApp> {
  KCThemeMode modeTheme = KCThemeMode.systeme;
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      final lg = prefs.getString('kc_langue');
      if (lg != null && lg.isNotEmpty && mounted) setState(() { langue = lg; Tr.langue = lg; });
    });
  }
  Future<void> _changerLangue(String l) async {
    setState(() { langue = l; Tr.langue = l; });
    (await SharedPreferences.getInstance()).setString('kc_langue', l);
  }
  String langue = 'fr';
  int ongletActif = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KC-VPN',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: modeTheme.toFlutterThemeMode(),
      home: Scaffold(
        body: IndexedStack(
          index: ongletActif,
          children: [
            const AccueilScreen(),
            ForfaitsScreen(),
            const JournalPage(),
            ParametresScreen(
              token: 'KC-4F2A-9B01-7C3D',
              nombreParrains: 2,
              modeTheme: modeTheme,
              onChangerTheme: (m) => setState(() => modeTheme = m),
              langue: langue,
              onChangerLangue: (l) => _changerLangue(l),
              estVersionAdmin: estVersionAdmin,
              onOuvrirAdmin: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: ongletActif,
          onDestinationSelected: (i) => setState(() => ongletActif = i),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined), label: Tr.t('accueil')),
            NavigationDestination(icon: const Icon(Icons.sim_card_outlined), label: Tr.t('forfaits')),
            NavigationDestination(icon: const Icon(Icons.article_outlined), label: 'Journal'),
            NavigationDestination(icon: const Icon(Icons.settings_outlined), label: Tr.t('parametres')),
          ],
        ),
      ),
    );
  }
}
