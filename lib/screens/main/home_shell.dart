import 'package:material_ui/material_ui.dart';

import 'me.dart';
import 'program.dart';
import 'today.dart';
import 'us.dart';

/// Les 4 onglets de l'appli.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _pages = [TodayScreen(), ProgramScreen(), UsScreen(), MeScreen()];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: _tab, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Text('🏠', style: TextStyle(fontSize: 22)), label: "Aujourd'hui"),
            NavigationDestination(icon: Text('🗺️', style: TextStyle(fontSize: 22)), label: 'Programme'),
            NavigationDestination(icon: Text('💞', style: TextStyle(fontSize: 22)), label: 'Nous'),
            NavigationDestination(icon: Text('👤', style: TextStyle(fontSize: 22)), label: 'Moi'),
          ],
        ),
      );
}
