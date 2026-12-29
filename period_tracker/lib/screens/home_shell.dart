import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../widgets/floating_tab_bar.dart';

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

  static const _titles = ['Vibe Check', 'Cycle Map', 'Spill the Tea', 'Tweaks'];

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
      bottomNavigationBar: FloatingTabBar(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
        items: const [
          TabItem('Vibe Check', Iconsax.heart_copy, Iconsax.heart),
          TabItem('Cycle Map', Iconsax.calendar_2_copy, Iconsax.calendar_2),
          TabItem('The Tea', Iconsax.chart_21_copy, Iconsax.chart_21),
          TabItem('Tweaks', Iconsax.setting_2_copy, Iconsax.setting_2),
        ],
      ),
    ));
  }
}
