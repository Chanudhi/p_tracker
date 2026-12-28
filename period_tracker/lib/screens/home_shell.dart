import 'package:flutter/material.dart';

import '../services/cycle_store.dart';
import 'calendar_screen.dart';
import 'insights_screen.dart';
import 'overview_screen.dart';
import 'settings_screen.dart';

/// Bottom-navigation shell. Tabs live in an [IndexedStack] so they keep their
/// scroll position and calendar selection when you switch between them.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});
  final CycleStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['Today', 'Calendar', 'Insights', 'Settings'];

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => IndexedStack(
          index: _index,
          children: [
            OverviewScreen(store: store),
            CalendarScreen(store: store),
            InsightsScreen(store: store),
            SettingsScreen(store: store),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.favorite_border_rounded),
            selectedIcon: Icon(Icons.favorite_rounded),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
