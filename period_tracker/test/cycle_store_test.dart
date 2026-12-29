import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracker/models/day_log.dart';
import 'package:period_tracker/services/cycle_store.dart';
import 'package:period_tracker/services/storage.dart';
import 'package:period_tracker/utils/date_utils.dart';

Future<CycleStore> newStore([MemoryStorage? storage]) async {
  final s = CycleStore(storage: storage ?? MemoryStorage());
  await s.load();
  return s;
}

void main() {
  group('date utils', () {
    test('dayKey round trips', () {
      final d = DateTime(2026, 3, 7);
      expect(dayKey(d), '2026-03-07');
      expect(parseDayKey('2026-03-07'), d);
      expect(parseDayKey('nonsense'), isNull);
    });

    test('daysBetween ignores time of day', () {
      expect(
        daysBetween(DateTime(2026, 1, 1, 23, 59), DateTime(2026, 1, 2, 0, 1)),
        1,
      );
    });
  });

  group('predictions', () {
    test('no data means no phase', () async {
      final s = await newStore();
      expect(s.phase, Phase.none);
      expect(s.nextPeriodStart, isNull);
    });

    test('starting a period predicts the next one', () async {
      final s = await newStore();
      final start = addDays(today(), -2);
      s.startPeriod(start);
      expect(s.lastStart, start);
      expect(s.nextPeriodStart, addDays(start, 28));
      expect(s.cycleDay, 3);
      expect(s.phase, Phase.period);
      expect(s.isPeriodDay(start), isTrue);
    });

    test('ovulation is 14 days before the next period', () async {
      final s = await newStore();
      s.startPeriod(addDays(today(), -2));
      final ov = s.nextOvulation!;
      expect(daysBetween(ov, s.nextPeriodStart!), 15);
      expect(s.kindOf(ov), DayKind.ovulation);
      expect(s.kindOf(addDays(ov, -3)), DayKind.fertile);
    });

    test('a late period is reported, not clamped', () async {
      final s = await newStore();
      s.startPeriod(addDays(today(), -33));
      expect(s.daysLate, 5);
      expect(s.phase, Phase.late);
      expect(s.cycleProgress, 1.0);
    });

    test('learns cycle length from history', () async {
      final s = await newStore();
      final t = today();
      s.startPeriod(addDays(t, -70)); // + full period days
      s.startPeriod(addDays(t, -40));
      s.startPeriod(addDays(t, -10));
      expect(s.cycleLengths, [30, 30]);
      // Shrinkage: two cycles only pull the 28-day prior part of the way.
      expect(s.effectiveCycleLength, 29);
      s.setLearn(false);
      expect(s.effectiveCycleLength, 28);
    });

    test('period changing the length setting updates predictions', () async {
      final s = await newStore();
      s.startPeriod(addDays(today(), -2));
      s.setLearn(false);
      s.setCycleLength(35);
      expect(s.nextPeriodStart, addDays(s.lastStart!, 35));
    });
  });

  group('logs and persistence', () {
    test('moods and symptoms survive a restart', () async {
      final storage = MemoryStorage();
      final s = await newStore(storage);
      final d = today();
      s.setLog(
          d, const DayLog(mood: 'happy', symptoms: {'cramps'}, note: 'hi'));
      s.startPeriod(d);

      final again = await newStore(storage);
      final log = again.logFor(d)!;
      expect(log.mood, 'happy');
      expect(log.symptoms, {'cramps'});
      expect(log.note, 'hi');
      expect(again.isPeriodDay(d), isTrue);
    });

    test('empty logs are removed', () async {
      final s = await newStore();
      final d = today();
      s.setLog(d, const DayLog(mood: 'calm'));
      s.setLog(d, const DayLog());
      expect(s.logFor(d), isNull);
    });

    test('clearAll really clears', () async {
      final storage = MemoryStorage();
      final s = await newStore(storage);
      s.startPeriod(today());
      await s.clearAll();
      expect(s.hasData, isFalse);
      expect(s.onboarded, isFalse);
      expect(storage.value, isNull);
    });

    test('corrupt storage does not crash', () async {
      final s = await newStore(MemoryStorage('{not json'));
      expect(s.loaded, isTrue);
      expect(s.hasData, isFalse);
    });

    test('restore rejects garbage and keeps data', () async {
      final s = await newStore();
      s.startPeriod(today());
      expect(s.restoreFromJson('hello'), isFalse);
      expect(s.hasData, isTrue);
    });

    test('undo snapshot restores data', () async {
      final s = await newStore();
      final before = s.toJsonString();
      s.startPeriod(today());
      expect(s.hasData, isTrue);
      expect(s.restoreFromJson(before), isTrue);
      expect(s.hasData, isFalse);
    });

    test('migrates version 1 data', () async {
      const legacy = '{"lastPeriod":"2026-01-10T10:20:00.000","cycleLength":30,'
          '"periodLength":4,"periodDays":["2026-01-10T10:20:00.000"]}';
      final s = await newStore(MemoryStorage(null, legacy));
      expect(s.cycleLength, 30);
      expect(s.periodLength, 4);
      expect(s.isPeriodDay(DateTime(2026, 1, 10)), isTrue);
      expect(s.onboarded, isTrue);
    });

    test('settings are clamped to sane values', () async {
      final s = await newStore();
      s.setCycleLength(9999);
      s.setPeriodLength(0);
      expect(s.cycleLength, 45);
      expect(s.periodLength, 2);
    });
  });
}
