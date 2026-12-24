import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../content/content.dart';
import '../../state/app_state.dart';
import 'challenges.dart';
import 'me.dart';
import 'program.dart';
import 'today.dart';

/// Les 4 onglets : ce qu'il y a à faire aujourd'hui, le programme, les défis, et moi.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _pages = [TodayScreen(), ProgramScreen(), ChallengesScreen(), MeScreen()];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final left = ChallengesScreen.remaining(context.read<Content>(), s);
    Widget icon(String e) => Text(e, style: const TextStyle(fontSize: 22));
    return Scaffold(
      body: IndexedStack(index: _tab, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: icon('☀️'), label: "Aujourd'hui"),
          NavigationDestination(icon: icon('🗺️'), label: 'Programme'),
          NavigationDestination(
            icon: Badge(isLabelVisible: left > 0, label: Text('$left'), child: icon('🎯')),
            label: 'Défis',
          ),
          NavigationDestination(icon: icon('👤'), label: 'Moi'),
        ],
      ),
    );
  }
}
