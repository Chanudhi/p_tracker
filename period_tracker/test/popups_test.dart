import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracker/theme/app_theme.dart';
import 'package:period_tracker/widgets/popups.dart';

Widget _host(Future<void> Function(BuildContext) run) => MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (c) => Scaffold(
          body: Center(
            child: ElevatedButton(onPressed: () => run(c), child: const Text('go')),
          ),
        ),
      ),
    );

void main() {
  testWidgets('confirm card returns the pressed choice', (t) async {
    bool? result;
    await t.pumpWidget(_host((c) async {
      result = await showDotConfirm(c,
          title: 'Sure?', message: 'Really?', yes: 'Yep', no: 'Nope');
    }));
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Sure?'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await t.tap(find.text('Yep'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(result, true);
  });

  testWidgets('date picker returns the tapped day', (t) async {
    DateTime? result;
    final now = DateTime.now();
    await t.pumpWidget(_host((c) async {
      result = await showDotDatePicker(c,
          initial: now,
          first: now.subtract(const Duration(days: 60)),
          last: now,
          title: 'Pick');
    }));
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(DatePickerDialog), findsNothing);
    await t.tap(find.text('Done'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(result, DateTime(now.year, now.month, now.day));
  });

  testWidgets('time picker returns a time and can be cancelled', (t) async {
    TimeOfDay? result;
    await t.pumpWidget(_host((c) async {
      result = await showDotTimePicker(c,
          initial: const TimeOfDay(hour: 20, minute: 5));
    }));
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.text('Done'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(result, const TimeOfDay(hour: 20, minute: 5));
  });
}
