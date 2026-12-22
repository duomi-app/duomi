import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'content/content.dart';
import 'screens/main/home_shell.dart';
import 'screens/onboarding/welcome.dart';
import 'state/app_state.dart';
import 'sync/sync.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  final content = await Content.load();
  final state = AppState();
  await state.load();
  try {
    await Sync.init(state);
  } catch (e) {
    debugPrint('Connexion impossible : $e');
    runApp(const _OfflineApp());
    return;
  }
  runApp(DuomiApp(content: content, state: state));
}

/// Affiché si le serveur est injoignable au démarrage (pas d'internet).
class _OfflineApp extends StatelessWidget {
  const _OfflineApp();
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                "📶\n\nPas de connexion pour le moment.\nVérifie ton internet, puis ferme et rouvre Duomi.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18),
              ),
            ),
          ),
        ),
      );
}

class DuomiApp extends StatelessWidget {
  const DuomiApp({super.key, required this.content, required this.state});
  final Content content;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<Content>.value(value: content),
        ChangeNotifierProvider<AppState>.value(value: state),
      ],
      child: MaterialApp(
        title: 'Duomi',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: Consumer<AppState>(
          builder: (_, s, _) => s.onboardingDone ? const HomeShell() : const WelcomeScreen(),
        ),
      ),
    );
  }
}
