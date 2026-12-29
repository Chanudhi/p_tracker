import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracker/models/day_log.dart';
import 'package:period_tracker/services/cycle_store.dart';
import 'package:period_tracker/services/report.dart';
import 'package:period_tracker/services/storage.dart';
import 'package:period_tracker/utils/date_utils.dart';

Future<CycleStore> _store([MemoryStorage? m]) async {
  final s = CycleStore(storage: m ?? MemoryStorage());
  await s.load();
  return s;
}

void main() {
  group('pregnancy mode', () {
    test('weeks, due date and trimester from the last period', () async {
      final s = await _store();
      expect(s.pregnant, isFalse);
      expect(s.startPregnancy(addDays(today(), -100)), isTrue);
      expect(s.pregnant, isTrue);
      expect(s.pregnancyDays, 100);
      expect(s.pregnancyWeek, 14);
      expect(s.pregnancyDayOfWeek, 2);
      expect(s.trimester, 2);
      expect(daysBetween(s.pregnancyLmp!, s.dueDate!), 280);
      expect(s.pregnancyOverdue, isFalse);
    });

    test('trimester boundaries', () async {
      final s = await _store();
      s.startPregnancy(addDays(today(), -(13 * 7 + 6)));
      expect(s.trimester, 1);
      s.startPregnancy(addDays(today(), -(14 * 7)));
      expect(s.trimester, 2);
      s.startPregnancy(addDays(today(), -(28 * 7)));
      expect(s.trimester, 3);
    });

    test('rejects dates in the future or far in the past', () async {
      final s = await _store();
      expect(s.startPregnancy(addDays(today(), 3)), isFalse);
      expect(s.startPregnancy(addDays(today(), -400)), isFalse);
      expect(s.pregnant, isFalse);
    });

    test('due date input maps back to the same due date', () async {
      final s = await _store();
      final due = addDays(today(), 150);
      expect(s.startPregnancyFromDueDate(due), isTrue);
      expect(sameDay(s.dueDate!, due), isTrue);
    });

    test('pauses period predictions and reminders data; ending resumes',
        () async {
      final s = await _store();
      s.startPeriod(addDays(today(), -10));
      expect(s.nextPeriodStart, isNotNull);
      s.startPregnancy(addDays(today(), -30));
      expect(s.nextPeriodStart, isNull);
      expect(s.phase, Phase.none);
      expect(s.healthFlags, isEmpty);
      expect(s.kindOf(addDays(today(), 10)), DayKind.none);
      s.endPregnancy();
      expect(s.nextPeriodStart, isNotNull);
    });

    test('survives a restart and is cleared by clearAll', () async {
      final mem = MemoryStorage();
      final a = await _store(mem);
      a.startPregnancy(addDays(today(), -50));
      final b = await _store(mem);
      expect(b.pregnant, isTrue);
      expect(b.pregnancyDays, 50);
      await b.clearAll();
      expect(b.pregnant, isFalse);
    });

    test('shows up in backups and restores', () async {
      final a = await _store();
      a.startPregnancy(addDays(today(), -20));
      final text = a.toJsonString();
      expect(json.decode(text)['pregLmp'], isNotNull);
      final b = await _store();
      expect(b.restoreFromJson(text), isTrue);
      expect(b.pregnant, isTrue);
    });
  });

  group('doctor report', () {
    test('builds a valid PDF with data', () async {
      final s = await _store();
      for (final off in [-90, -62, -34, -6]) {
        s.startPeriod(addDays(today(), off));
      }
      s.setLog(addDays(today(), -5),
          const DayLog(mood: 'tired', symptoms: {'cramps'}, note: 'x'));
      final bytes = await buildDoctorReport(s);
      expect(bytes.length, greaterThan(1000));
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });

    test('also works with no data and in pregnancy mode', () async {
      final s = await _store();
      expect((await buildDoctorReport(s)).length, greaterThan(500));
      s.startPregnancy(addDays(today(), -60));
      expect((await buildDoctorReport(s)).length, greaterThan(500));
    });
  });
}
