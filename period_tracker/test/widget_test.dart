import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracker/main.dart';
import 'package:period_tracker/services/cycle_store.dart';
import 'package:period_tracker/services/storage.dart';
import 'package:period_tracker/utils/date_utils.dart';

void main() {
  testWidgets('first launch shows onboarding, then the Today tab',
      (tester) async {
    final store = CycleStore(storage: MemoryStorage());
    await store.load();
    await tester.pumpWidget(PeriodTrackerApp(store: store));

    expect(find.text("Hi, I'm Dot!"), findsOneWidget);

    store.completeOnboarding(
      lastPeriodStart: addDays(today(), -3),
      cycle: 28,
      period: 5,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Today'), findsWidgets);
    expect(find.text('Period'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('can switch through every tab without errors', (tester) async {
    final store = CycleStore(storage: MemoryStorage());
    await store.load();
    store.completeOnboarding(
      lastPeriodStart: addDays(today(), -10),
      cycle: 28,
      period: 5,
    );
    await tester.pumpWidget(PeriodTrackerApp(store: store));
    await tester.pump(const Duration(seconds: 1));

    for (final label in ['Calendar', 'Insights', 'Settings', 'Today']) {
      await tester.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull, reason: 'tab $label');
    }
  });
}
