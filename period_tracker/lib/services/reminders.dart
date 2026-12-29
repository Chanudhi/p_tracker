import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../utils/date_utils.dart';
import 'cycle_store.dart';
import 'storage.dart';

/// What the user wants to be reminded about. Stored on the device only.
class ReminderStore extends ChangeNotifier {
  ReminderStore({Storage? storage})
      : _storage = storage ?? PrefsStorage(key: 'reminders_v1');
  final Storage _storage;

  bool periodDue = false;
  int daysBefore = 2;
  bool daily = false;
  int dailyHour = 20;
  int dailyMinute = 0;

  /// Neutral wording so a lock-screen glance reveals nothing.
  bool discreet = true;

  bool get anyOn => periodDue || daily;

  Future<void> load() async {
    final m = tryDecodeMap(await _storage.read());
    if (m == null) return;
    periodDue = m['periodDue'] == true;
    daysBefore = ((m['daysBefore'] as num?)?.toInt() ?? 2).clamp(1, 7);
    daily = m['daily'] == true;
    dailyHour = ((m['dailyHour'] as num?)?.toInt() ?? 20).clamp(0, 23);
    dailyMinute = ((m['dailyMinute'] as num?)?.toInt() ?? 0).clamp(0, 59);
    discreet = m['discreet'] != false;
  }

  Future<void> update({
    bool? periodDue,
    int? daysBefore,
    bool? daily,
    int? dailyHour,
    int? dailyMinute,
    bool? discreet,
  }) async {
    this.periodDue = periodDue ?? this.periodDue;
    this.daysBefore = (daysBefore ?? this.daysBefore).clamp(1, 7);
    this.daily = daily ?? this.daily;
    this.dailyHour = dailyHour ?? this.dailyHour;
    this.dailyMinute = dailyMinute ?? this.dailyMinute;
    this.discreet = discreet ?? this.discreet;
    await _storage.write(json.encode({
      'periodDue': this.periodDue,
      'daysBefore': this.daysBefore,
      'daily': this.daily,
      'dailyHour': this.dailyHour,
      'dailyMinute': this.dailyMinute,
      'discreet': this.discreet,
    }));
    notifyListeners();
  }
}

/// The platform side of notifications, behind an interface so tests can
/// replace it.
abstract class Notifier {
  Future<bool> requestPermission();
  Future<void> cancelAll();
  Future<void> scheduleOnce(int id, DateTime when, String title, String body);
  Future<void> scheduleDaily(
      int id, int hour, int minute, String title, String body);
  Future<void> showNow(String title, String body);
}

class NoopNotifier implements Notifier {
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> cancelAll() async {}
  @override
  Future<void> scheduleOnce(
      int id, DateTime when, String title, String body) async {}
  @override
  Future<void> scheduleDaily(
      int id, int hour, int minute, String title, String body) async {}
  @override
  Future<void> showNow(String title, String body) async {}
}

class LocalNotifier implements Notifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final name = (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_dot'),
      ),
    );
    _ready = true;
  }

  /// Dot-styled look: a drop in the status bar, Dot as the big picture, the
  /// app's rose as accent colour and the full text shown when expanded.
  static NotificationDetails _details(String body) => NotificationDetails(
        android: AndroidNotificationDetails(
          'reminders',
          'Reminders',
          channelDescription: 'Period and daily log reminders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          visibility: NotificationVisibility.private,
          icon: 'ic_stat_dot',
          color: const Color(0xFFEF5B86),
          largeIcon: const DrawableResourceAndroidBitmap('ic_dot_large'),
          styleInformation: BigTextStyleInformation(body),
          category: AndroidNotificationCategory.reminder,
        ),
      );

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return (await android?.requestNotificationsPermission()) ?? true;
  }

  @override
  Future<void> showNow(String title, String body) async {
    await _init();
    await _plugin.show(
      id: 99,
      title: title,
      body: body,
      notificationDetails: _details(body),
    );
  }

  @override
  Future<void> cancelAll() async {
    await _init();
    await _plugin.cancelAll();
  }

  @override
  Future<void> scheduleOnce(
      int id, DateTime when, String title, String body) async {
    await _init();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details(body),
      // Inexact: no special "exact alarm" permission is needed, and a
      // reminder a few minutes late is fine.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> scheduleDaily(
      int id, int hour, int minute, String title, String body) async {
    await _init();
    final now = tz.TZDateTime.now(tz.local);
    var first =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!first.isAfter(now)) first = first.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: first,
      notificationDetails: _details(body),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}

/// Keeps the scheduled notifications in step with predictions and settings.
class ReminderScheduler {
  ReminderScheduler(this.notifier, this.store, this.settings);
  final Notifier notifier;
  final CycleStore store;
  final ReminderStore settings;

  static const periodId = 1;
  static const dailyId = 2;

  String? _lastSignature;

  /// What would be scheduled right now. Pure, so it can be tested.
  List<PlannedReminder> plan(DateTime now) {
    final out = <PlannedReminder>[];
    final s = settings;
    final d = s.discreet;
    if (s.periodDue && !store.pregnant) {
      final next = store.nextPeriodStart;
      if (next != null) {
        final at = addDays(next, -s.daysBefore);
        final when = DateTime(at.year, at.month, at.day, 9);
        if (when.isAfter(now)) {
          out.add(PlannedReminder(
            periodId,
            when,
            d ? 'Dot' : 'Psst, Dot here',
            d
                ? 'You have a reminder.'
                : (s.daysBefore == 1
                    ? 'Your period may show up tomorrow. Heating pad and '
                        'snacks on standby?'
                    : 'Your period may show up in ${s.daysBefore} days. '
                        'Time to stock up on snacks and cozy things.'),
          ));
        }
      }
    }
    if (s.daily) {
      out.add(PlannedReminder(
        dailyId,
        DateTime(now.year, now.month, now.day, s.dailyHour, s.dailyMinute),
        d ? 'Dot' : 'How was today, superstar?',
        d
            ? 'Time for your daily check-in.'
            : 'Tell Dot how you feel. It takes ten seconds.',
        daily: true,
      ));
    }
    return out;
  }

  /// Reschedules only when something relevant changed.
  Future<void> sync({DateTime? now, bool force = false}) async {
    final t = now ?? DateTime.now();
    final planned = plan(t);
    final sig = planned
        .map((p) => '${p.id}|${p.when.toIso8601String()}|${p.title}|${p.body}')
        .join(';');
    if (!force && sig == _lastSignature) return;
    _lastSignature = sig;
    await notifier.cancelAll();
    for (final p in planned) {
      if (p.daily) {
        await notifier.scheduleDaily(
            p.id, p.when.hour, p.when.minute, p.title, p.body);
      } else {
        await notifier.scheduleOnce(p.id, p.when, p.title, p.body);
      }
    }
  }
}

class PlannedReminder {
  const PlannedReminder(this.id, this.when, this.title, this.body,
      {this.daily = false});
  final int id;
  final DateTime when;
  final String title;
  final String body;
  final bool daily;
}
