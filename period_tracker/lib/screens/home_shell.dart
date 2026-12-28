import 'package:flutter/material.dart';
import '../theme/ph.dart';

import '../services/auth_store.dart';
import '../services/cycle_store.dart';
import '../widgets/fx.dart';
import 'calendar_screen.dart';
import 'insights_screen.dart';
import 'overview_screen.dart';
import 'settings_screen.dart';

/// Bottom-navigation shell. Tabs live in an [IndexedStack] so they keep their
/// scroll position and calendar selection when you switch between them.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store, required this.auth});
  final CycleStore store;
  final AuthStore auth;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['Today', 'Calendar', 'Insights', 'Settings'];

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return SoftBackdrop(
        child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(_titles[_index])),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => IndexedStack(
          index: _index,
          children: [
            OverviewScreen(store: store, name: widget.auth.name),
            CalendarScreen(store: store),
            InsightsScreen(store: store),
            SettingsScreen(store: store, auth: widget.auth),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(PhosphorIconsRegular.heart),
            selectedIcon: Icon(PhosphorIconsFill.heart),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(PhosphorIconsRegular.calendarBlank),
            selectedIcon: Icon(PhosphorIconsFill.calendarBlank),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(PhosphorIconsRegular.chartBar),
            selectedIcon: Icon(PhosphorIconsFill.chartBar),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(PhosphorIconsRegular.gearSix),
            selectedIcon: Icon(PhosphorIconsFill.gearSix),
            label: 'Settings',
          ),
        ],
      ),
    ));
  }
}
