import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/cycle_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = CycleStore();
  await store.load();
  runApp(PeriodTrackerApp(store: store));
}

class PeriodTrackerApp extends StatelessWidget {
  const PeriodTrackerApp({super.key, required this.store});
  final CycleStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => MaterialApp(
        title: 'Period Tracker',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: store.themeMode,
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: store.onboarded
              ? HomeShell(key: const ValueKey('home'), store: store)
              : OnboardingScreen(
                  key: const ValueKey('onboarding'), store: store),
        ),
      ),
    );
  }
}
