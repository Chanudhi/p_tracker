import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/auth_store.dart';
import 'services/cycle_store.dart';
import 'theme/app_theme.dart';
import 'widgets/fx.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = CycleStore();
  final auth = AuthStore();
  await Future.wait([store.load(), auth.load()]);
  runApp(PeriodTrackerApp(store: store, auth: auth, splash: true));
}

class PeriodTrackerApp extends StatefulWidget {
  const PeriodTrackerApp({
    super.key,
    required this.store,
    required this.auth,
    this.splash = false,
  });
  final CycleStore store;
  final AuthStore auth;

  /// Show the animated splash for a moment on launch.
  final bool splash;

  @override
  State<PeriodTrackerApp> createState() => _PeriodTrackerAppState();
}

class _PeriodTrackerAppState extends State<PeriodTrackerApp>
    with SingleTickerProviderStateMixin {
  // A controller instead of a Timer so tests never see a pending timer.
  late final AnimationController _splash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState();
    if (widget.splash) {
      _splash.forward();
    } else {
      _splash.value = 1;
    }
  }

  @override
  void dispose() {
    _splash.dispose();
    super.dispose();
  }

  Widget _screen() {
    if (_splash.value < 1) return const SplashScreen(key: ValueKey('splash'));
    if (!widget.auth.ready) {
      return LoginScreen(key: const ValueKey('login'), auth: widget.auth);
    }
    if (!widget.store.onboarded) {
      return OnboardingScreen(
          key: const ValueKey('onboarding'), store: widget.store);
    }
    return HomeShell(
        key: const ValueKey('home'), store: widget.store, auth: widget.auth);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.auth, _splash]),
      builder: (context, _) => MaterialApp(
        title: 'Period Tracker',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: widget.store.themeMode,
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween(begin: 0.96, end: 1.0).animate(anim),
              child: child,
            ),
          ),
          child: _screen(),
        ),
      ),
    );
  }
}
