import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracker/services/app_lock.dart';
import 'package:period_tracker/services/cycle_store.dart';
import 'package:period_tracker/services/encrypted_storage.dart';
import 'package:period_tracker/services/reminders.dart';
import 'package:period_tracker/services/storage.dart';
import 'package:period_tracker/utils/date_utils.dart';

class _Bio implements Biometrics {
  _Bio(this.ok);
  final bool ok;
  @override
  Future<bool> available() async => true;
  @override
  Future<bool> authenticate(String reason) async => ok;
}

class _Recorder implements Notifier {
  @override
  Future<void> showNow(String title, String body) async {}
  final calls = <String>[];
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> cancelAll() async => calls.add('cancel');
  @override
  Future<void> scheduleOnce(int id, DateTime when, String t, String b) async =>
      calls.add('once:$id');
  @override
  Future<void> scheduleDaily(int id, int h, int m, String t, String b) async =>
      calls.add('daily:$id');
}

void main() {
  group('EncryptedStorage', () {
    test('round trips and is not plaintext on disk', () async {
      final raw = MemoryStorage();
      final s = EncryptedStorage(raw, MemoryKeyProvider());
      await s.write('{"secret":"cramps on 2026-01-02"}');
      expect(raw.value, startsWith('enc1:'));
      expect(raw.value, isNot(contains('cramps')));
      expect(await s.read(), '{"secret":"cramps on 2026-01-02"}');
    });

    test('same text encrypts differently each time (random IV)', () async {
      final raw = MemoryStorage();
      final s = EncryptedStorage(raw, MemoryKeyProvider());
      await s.write('hello');
      final a = raw.value;
      await s.write('hello');
      expect(raw.value, isNot(a));
    });

    test('legacy plaintext is readable and upgraded in place', () async {
      final raw = MemoryStorage('{"v":2}');
      final s = EncryptedStorage(raw, MemoryKeyProvider());
      expect(await s.read(), '{"v":2}');
      expect(raw.value, startsWith('enc1:'));
      expect(await s.read(), '{"v":2}');
    });

    test('tampered data or a wrong key reads as empty, not garbage', () async {
      final raw = MemoryStorage();
      await EncryptedStorage(raw, MemoryKeyProvider()).write('data');
      final wrong = MemoryKeyProvider(
          Uint8List.fromList(List.generate(32, (i) => 99 - i)));
      expect(await EncryptedStorage(raw, wrong).read(), isNull);

      final s = EncryptedStorage(raw, MemoryKeyProvider());
      raw.value = '${raw.value!.substring(0, raw.value!.length - 4)}AAAA';
      expect(await s.read(), isNull);
    });

    test('cycle store works on top of it', () async {
      final raw = MemoryStorage();
      final a = CycleStore(storage: EncryptedStorage(raw, MemoryKeyProvider()));
      await a.load();
      a.startPeriod(addDays(today(), -3));
      await Future<void>.delayed(
          const Duration(milliseconds: 50)); // async write
      final b = CycleStore(storage: EncryptedStorage(raw, MemoryKeyProvider()));
      await b.load();
      expect(b.hasData, isTrue);
    });
  });

  group('AppLock', () {
    test('pin validation, lock and unlock', () async {
      final l = AppLock(storage: MemoryStorage());
      await l.load();
      expect(l.enabled, isFalse);
      expect(await l.setPin('12'), isNotNull);
      expect(await l.setPin('abcd'), isNotNull);
      expect(await l.setPin('1234'), isNull);
      expect(l.enabled, isTrue);
      expect(l.locked, isFalse);
      l.lock();
      expect(l.locked, isTrue);
      expect(l.unlockWithPin('0000'), isFalse);
      expect(l.unlockWithPin('1234'), isTrue);
      expect(l.locked, isFalse);
    });

    test('starts locked after a restart and never stores the PIN', () async {
      final mem = MemoryStorage();
      final a = AppLock(storage: mem);
      await a.setPin('4321');
      expect(mem.value, isNot(contains('4321')));
      final b = AppLock(storage: mem);
      await b.load();
      expect(b.locked, isTrue);
      expect(b.unlockWithPin('4321'), isTrue);
    });

    test('five wrong PINs block the keypad for a while', () async {
      final l = AppLock(storage: MemoryStorage());
      await l.setPin('1234');
      l.lock();
      final t = DateTime(2026, 1, 1, 12);
      for (var i = 0; i < 5; i++) {
        expect(l.unlockWithPin('0000', now: t), isFalse);
      }
      expect(l.blockedSeconds(t), greaterThan(0));
      // Even the right PIN is refused while blocked.
      expect(l.unlockWithPin('1234', now: t), isFalse);
      final later = t.add(const Duration(minutes: 2));
      expect(l.blockedSeconds(later), 0);
      expect(l.unlockWithPin('1234', now: later), isTrue);
    });

    test('turning the lock off needs the right PIN', () async {
      final l = AppLock(storage: MemoryStorage());
      await l.setPin('1234');
      expect(await l.disable('9999'), isFalse);
      expect(l.enabled, isTrue);
      expect(await l.disable('1234'), isTrue);
      expect(l.enabled, isFalse);
    });

    test('locks after the timeout in the background, not before', () async {
      final l = AppLock(storage: MemoryStorage());
      await l.setPin('1234');
      final t = DateTime(2026, 1, 1, 12);
      l.appPaused(t);
      l.appResumed(t.add(const Duration(seconds: 5)));
      expect(l.locked, isFalse);
      l.appPaused(t);
      l.appResumed(t.add(const Duration(minutes: 5)));
      expect(l.locked, isTrue);
    });

    test('biometrics unlock only when enabled', () async {
      final l = AppLock(storage: MemoryStorage(), biometrics: _Bio(true));
      await l.setPin('1234');
      l.lock();
      expect(await l.unlockWithBiometrics(), isFalse);
      await l.setBiometrics(true);
      expect(await l.unlockWithBiometrics(), isTrue);
      expect(l.locked, isFalse);

      final no = AppLock(storage: MemoryStorage(), biometrics: _Bio(false));
      await no.setPin('1234');
      await no.setBiometrics(true);
      no.lock();
      expect(await no.unlockWithBiometrics(), isFalse);
      expect(no.locked, isTrue);
    });
  });

  group('Reminders', () {
    Future<(CycleStore, ReminderStore)> setup() async {
      final store = CycleStore(storage: MemoryStorage());
      await store.load();
      store.startPeriod(addDays(today(), -5));
      final r = ReminderStore(storage: MemoryStorage());
      return (store, r);
    }

    test('nothing is planned when everything is off', () async {
      final (store, r) = await setup();
      expect(ReminderScheduler(NoopNotifier(), store, r).plan(DateTime.now()),
          isEmpty);
    });

    test('period reminder lands N days before at 9:00', () async {
      final (store, r) = await setup();
      await r.update(periodDue: true, daysBefore: 3);
      final plan =
          ReminderScheduler(NoopNotifier(), store, r).plan(DateTime.now());
      expect(plan, hasLength(1));
      final expected = addDays(store.nextPeriodStart!, -3);
      expect(plan.single.when,
          DateTime(expected.year, expected.month, expected.day, 9));
    });

    test('discreet wording hides the purpose', () async {
      final (store, r) = await setup();
      await r.update(periodDue: true, daily: true);
      final s = ReminderScheduler(NoopNotifier(), store, r);
      for (final p in s.plan(DateTime.now())) {
        expect(p.title.toLowerCase(), isNot(contains('period')));
        expect(p.body.toLowerCase(), isNot(contains('period')));
      }
      await r.update(discreet: false);
      expect(s.plan(DateTime.now()).first.body, contains('period'));
    });

    test('a reminder date in the past is skipped', () async {
      final (store, r) = await setup();
      await r.update(periodDue: true);
      final far = DateTime.now().add(const Duration(days: 400));
      expect(ReminderScheduler(NoopNotifier(), store, r).plan(far), isEmpty);
    });

    test('sync reschedules only when something changed', () async {
      final (store, r) = await setup();
      final rec = _Recorder();
      final s = ReminderScheduler(rec, store, r);
      await r.update(daily: true);
      await s.sync();
      expect(rec.calls, ['cancel', 'daily:2']);
      await s.sync();
      expect(rec.calls, hasLength(2));
      await r.update(dailyHour: 7);
      await s.sync();
      expect(rec.calls, hasLength(4));
    });

    test('settings persist and are clamped', () async {
      final mem = MemoryStorage();
      final a = ReminderStore(storage: mem);
      await a.update(
          periodDue: true, daysBefore: 99, daily: true, dailyHour: 6);
      final b = ReminderStore(storage: mem);
      await b.load();
      expect(b.periodDue, isTrue);
      expect(b.daysBefore, 7);
      expect(b.dailyHour, 6);
    });
  });
}
