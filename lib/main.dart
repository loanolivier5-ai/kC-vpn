import 'package:flutter/material.dart';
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
  String langue = 'fr';
  int ongletActif = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KC-vpn',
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
              onChangerLangue: (l) => setState(() { langue = l; Tr.langue = l; }),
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
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Accueil'),
            NavigationDestination(icon: Icon(Icons.sim_card_outlined), label: 'Forfaits'),
            NavigationDestination(icon: Icon(Icons.article_outlined), label: 'Journal'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Paramètres'),
          ],
        ),
      ),
    );
  }
}
