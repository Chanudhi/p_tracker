import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'screens/lock_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/app_lock.dart';
import 'services/auth_store.dart';
import 'services/cycle_store.dart';
import 'services/encrypted_storage.dart';
import 'services/reminders.dart';
import 'services/storage.dart';
import 'theme/app_theme.dart';
import 'widgets/fx.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Everything on disk is AES-256-GCM encrypted with a key that lives in the
  // platform keystore.
  final keys = SecureKeyProvider();
  Storage secure(Storage s) => EncryptedStorage(s, keys);

  final store = CycleStore(storage: secure(PrefsStorage()));
  final auth = AuthStore(storage: secure(PrefsStorage(key: 'account_v1')));
  final lock = AppLock(
    storage: secure(PrefsStorage(key: 'app_lock_v1')),
    biometrics: DeviceBiometrics(),
  );
  final reminders =
      ReminderStore(storage: secure(PrefsStorage(key: 'reminders_v1')));

  await Future.wait([store.load(), auth.load(), lock.load(), reminders.load()]);
  runApp(PeriodTrackerApp(
    store: store,
    auth: auth,
    lock: lock,
    reminders: reminders,
    notifier: LocalNotifier(),
    splash: true,
  ));
}

class PeriodTrackerApp extends StatefulWidget {
  PeriodTrackerApp({
    super.key,
    required this.store,
    required this.auth,
    AppLock? lock,
    ReminderStore? reminders,
    Notifier? notifier,
    this.splash = false,
  })  : lock = lock ?? AppLock(storage: MemoryStorage()),
        reminders = reminders ?? ReminderStore(storage: MemoryStorage()),
        notifier = notifier ?? NoopNotifier();

  final CycleStore store;
  final AuthStore auth;
  final AppLock lock;
  final ReminderStore reminders;
  final Notifier notifier;

  /// Show the animated splash for a moment on launch.
  final bool splash;

  @override
  State<PeriodTrackerApp> createState() => _PeriodTrackerAppState();
}

class _PeriodTrackerAppState extends State<PeriodTrackerApp>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // A controller instead of a Timer so tests never see a pending timer.
  late final AnimationController _splash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  late final ReminderScheduler _scheduler =
      ReminderScheduler(widget.notifier, widget.store, widget.reminders);

  void _resync() => unawaited(_scheduler.sync());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.splash) {
      _splash.forward();
    } else {
      _splash.value = 1;
    }
    // Predictions change whenever data does, so keep reminders in step.
    widget.store.addListener(_resync);
    _resync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.store.removeListener(_resync);
    _splash.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      widget.lock.appPaused();
    } else if (state == AppLifecycleState.resumed) {
      widget.lock.appResumed();
      _resync(); // the date may have rolled over
    }
  }

  Widget _screen() {
    if (_splash.value < 1) return const SplashScreen(key: ValueKey('splash'));
    if (widget.lock.locked) {
      return LockScreen(key: const ValueKey('lock'), lock: widget.lock);
    }
    if (!widget.auth.ready) {
      return LoginScreen(key: const ValueKey('login'), auth: widget.auth);
    }
    if (!widget.store.onboarded) {
      return OnboardingScreen(
          key: const ValueKey('onboarding'), store: widget.store);
    }
    return HomeShell(
      key: const ValueKey('home'),
      store: widget.store,
      auth: widget.auth,
      lock: widget.lock,
      reminders: widget.reminders,
      notifier: widget.notifier,
      onRemindersChanged: _resync,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable:
          Listenable.merge([widget.store, widget.auth, widget.lock, _splash]),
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
