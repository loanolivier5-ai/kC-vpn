import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

class _KCVpnUserAppState extends State<KCVpnUserApp> with WidgetsBindingObserver {
  KCThemeMode modeTheme = KCThemeMode.systeme;
  String langue = 'fr';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chargerPrefs();
  }

  Future<void> _chargerPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final th = prefs.getString('kc_theme');
    final lg = prefs.getString('kc_langue');
    if (!mounted) return;
    setState(() {
      if (th == 'clair') modeTheme = KCThemeMode.clair;
      else if (th == 'sombre') modeTheme = KCThemeMode.sombre;
      else if (th == 'systeme') modeTheme = KCThemeMode.systeme;
      if (lg != null && lg.isNotEmpty) { langue = lg; Tr.langue = lg; }
    });
  }

  Future<void> _sauverTheme(KCThemeMode m) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kc_theme', m.name);
  }

  Future<void> _sauverLangue(String l) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kc_langue', l);
  }
  int ongletActif = 0;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Tu reviens apres 3 min dehors -> verifie si tunnel fige
      try {
        final vpn = context.read<VpnService>();
        Future.delayed(const Duration(milliseconds: 500), () async { await vpn.reconnecterSiFige(); await vpn.reconnecterSiDeconnecte(); });
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: Tr.langueNotifier,
      builder: (context, _, __) => _buildApp(context),
    );
  }

  Widget _buildApp(BuildContext context) {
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
              onChangerTheme: (m) { setState(() => modeTheme = m); _sauverTheme(m); },
              langue: langue,
              onChangerLangue: (l) { setState(() { langue = l; Tr.langue = l; }); _sauverLangue(l); },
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
