import 'package:period_tracker/widgets/floating_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracker/main.dart';
import 'package:period_tracker/services/auth_store.dart';
import 'package:period_tracker/services/cycle_store.dart';
import 'package:period_tracker/services/storage.dart';
import 'package:period_tracker/utils/date_utils.dart';

void main() {
  loginTests();
  testWidgets('first launch shows onboarding, then the Today tab',
      (tester) async {
    final store = CycleStore(storage: MemoryStorage());
    await store.load();
    final auth = AuthStore(storage: MemoryStorage());
    await auth.continueAsGuest();
    await tester.pumpWidget(PeriodTrackerApp(store: store, auth: auth));

    expect(find.text("Hi, I'm Dot!"), findsOneWidget);

    store.completeOnboarding(
      lastPeriodStart: addDays(today(), -3),
      cycle: 28,
      period: 5,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Vibe Check'), findsWidgets);
    expect(find.text('Period'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('can switch through every tab without errors', (tester) async {
    final store = CycleStore(storage: MemoryStorage());
    await store.load();
    final auth = AuthStore(storage: MemoryStorage());
    await auth.continueAsGuest();
    store.completeOnboarding(
      lastPeriodStart: addDays(today(), -10),
      cycle: 28,
      period: 5,
    );
    await tester.pumpWidget(PeriodTrackerApp(store: store, auth: auth));
    await tester.pump(const Duration(seconds: 1));

    for (final label in ['Cycle Map', 'The Tea', 'Tweaks', 'Vibe Check']) {
      await tester.tap(find.descendant(
        of: find.byType(FloatingTabBar),
        matching: find.text(label),
      ));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull, reason: 'tab $label');
    }
  });
}

void loginTests() {
  testWidgets('login screen gates the app and sign up gets through',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = CycleStore(storage: MemoryStorage());
    await store.load();
    final auth = AuthStore(storage: MemoryStorage());
    await tester.pumpWidget(PeriodTrackerApp(store: store, auth: auth));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Create your account'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Your name'), 'Mia');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'), 'mia@x.co');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), 'secret1');
    await tester.tap(find.text('Create account'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(seconds: 1));

    expect(auth.ready, isTrue);
    expect(find.text("Hi, I'm Dot!"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
