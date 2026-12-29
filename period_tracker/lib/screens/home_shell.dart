import 'package:flutter/material.dart';
import '../theme/ph.dart';

import '../services/app_lock.dart';
import '../services/auth_store.dart';
import '../services/reminders.dart';
import '../services/cycle_store.dart';
import '../widgets/fx.dart';
import 'calendar_screen.dart';
import 'insights_screen.dart';
import 'overview_screen.dart';
import 'settings_screen.dart';

/// Bottom-navigation shell. Tabs live in an [IndexedStack] so they keep their
/// scroll position and calendar selection when you switch between them.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.store,
    required this.auth,
    required this.lock,
    required this.reminders,
    required this.notifier,
    required this.onRemindersChanged,
  });
  final CycleStore store;
  final AuthStore auth;
  final AppLock lock;
  final ReminderStore reminders;
  final Notifier notifier;
  final VoidCallback onRemindersChanged;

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
            SettingsScreen(
              store: store,
              auth: widget.auth,
              lock: widget.lock,
              reminders: widget.reminders,
              notifier: widget.notifier,
              onRemindersChanged: widget.onRemindersChanged,
            ),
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
