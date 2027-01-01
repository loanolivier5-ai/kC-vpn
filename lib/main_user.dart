import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'services/vpn_service.dart';
import 'services/utilisateur_service.dart';
import 'screens/accueil_screen.dart';
import 'screens/forfaits_screen.dart';
import 'screens/parametres_screen.dart';
import 'pages/journal_page.dart';
import 'l10n/traductions.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => VpnService()),
        ChangeNotifierProvider(create: (_) => UtilisateurService()),
      ],
      child: const KCVpnUserApp(),
    ),
  );
}

class KCVpnUserApp extends StatefulWidget {
  const KCVpnUserApp({super.key});
  @override
  State<KCVpnUserApp> createState() => _KCVpnUserAppState();
}

class _KCVpnUserAppState extends State<KCVpnUserApp> {
  KCThemeMode modeTheme = KCThemeMode.systeme;
  String langue = 'fr';
  int ongletActif = 0;

  @override
  Widget build(BuildContext context) {
    final userService = context.watch<UtilisateurService>();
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
              token: userService.tokenActif ?? '',
              nombreParrains: userService.nombreParrains,
              modeTheme: modeTheme,
              onChangerTheme: (m) => setState(() => modeTheme = m),
              langue: langue,
              onChangerLangue: (l) => setState(() { langue = l; Tr.langue = l; }),
              estVersionAdmin: false,
              onOuvrirAdmin: null,
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: ongletActif,
          onDestinationSelected: (i) => setState(() => ongletActif = i),
          destinations: [
            NavigationDestination(icon: Icon(Icons.home_outlined), label: Tr.t('accueil')),
            NavigationDestination(icon: Icon(Icons.sim_card_outlined), label: Tr.t('forfaits')),
            NavigationDestination(icon: Icon(Icons.article_outlined), label: 'Journal'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), label: Tr.t('parametres')),
          ],
        ),
      ),
    );
  }
}
