import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/day_log.dart';
import '../utils/date_utils.dart';
import 'predictor.dart';
import 'storage.dart';

enum Phase { none, period, follicular, fertile, ovulation, luteal, late }

enum DayKind { none, period, predictedPeriod, fertile, ovulation }

class PeriodRun {
  const PeriodRun(this.start, this.length);
  final DateTime start;
  final int length;
  DateTime get end => addDays(start, length - 1);
}

/// Single source of truth for the app. All dates are date-only.
class CycleStore extends ChangeNotifier {
  CycleStore({Storage? storage}) : _storage = storage ?? PrefsStorage();

  final Storage _storage;

  // ---- persisted state -------------------------------------------------
  final Set<String> _periodDays = {};
  final Map<String, DayLog> _logs = {};
  int cycleLength = 28;
  int periodLength = 5;
  bool learnFromHistory = true;
  bool onboarded = false;
  String themeModeName = 'system';
  bool loaded = false;

  /// First day of the last period while pregnancy mode is on, else null.
  DateTime? pregnancyLmp;

  // ---- derived state ---------------------------------------------------
  List<PeriodRun> _runs = [];
  List<int> _cycleLengths = [];
  final Set<String> _predictedPeriod = {};
  final Set<String> _fertile = {};
  final Set<String> _ovulation = {};

  // ======================================================================
  // Loading / saving
  // ======================================================================

  Future<void> load() async {
    try {
      final map = tryDecodeMap(await _storage.read());
      if (map != null) {
        _applyJson(map);
      } else {
        final legacy = tryDecodeMap(await _storage.readLegacy());
        if (legacy != null) _applyLegacy(legacy);
      }
    } catch (_) {
      // Corrupt data must never stop the app from opening.
      _reset();
    }
    loaded = true;
    _recompute();
    notifyListeners();
  }

  Map<String, dynamic> toJson() => {
        'v': 2,
        'onboarded': onboarded,
        'cycleLength': cycleLength,
        'periodLength': periodLength,
        'learn': learnFromHistory,
        'theme': themeModeName,
        'pregLmp': pregnancyLmp == null ? null : dayKey(pregnancyLmp!),
        'periodDays': _periodDays.toList()..sort(),
        'logs': {
          for (final e in _logs.entries) e.key: e.value.toJson(),
        },
      };

  String toJsonString() => json.encode(toJson());

  /// Replaces all data with [source]. Returns false (and changes nothing)
  /// when the text is not valid backup data.
  bool restoreFromJson(String source) {
    final map = tryDecodeMap(source);
    if (map == null || map['v'] != 2) return false;
    try {
      _reset();
      _applyJson(map);
    } catch (_) {
      _reset();
      _changed();
      return false;
    }
    _changed();
    return true;
  }

  void _reset() {
    _periodDays.clear();
    _logs.clear();
    cycleLength = 28;
    periodLength = 5;
    learnFromHistory = true;
    onboarded = false;
    themeModeName = 'system';
    pregnancyLmp = null;
  }

  void _applyJson(Map<String, dynamic> m) {
    onboarded = m['onboarded'] == true;
    cycleLength = _clampInt(m['cycleLength'], 20, 45, 28);
    periodLength = _clampInt(m['periodLength'], 2, 10, 5);
    learnFromHistory = m['learn'] != false;
    final t = m['theme'];
    themeModeName = (t == 'light' || t == 'dark') ? t as String : 'system';
    final p = m['pregLmp'];
    pregnancyLmp = p == null ? null : parseDayKey(p.toString());
    for (final k in (m['periodDays'] as List? ?? const [])) {
      final d = parseDayKey(k?.toString());
      if (d != null) _periodDays.add(dayKey(d));
    }
    final logs = m['logs'];
    if (logs is Map) {
      logs.forEach((k, v) {
        final d = parseDayKey(k.toString());
        if (d != null && v is Map) {
          final log = DayLog.fromJson(Map<String, dynamic>.from(v));
          if (!log.isEmpty) _logs[dayKey(d)] = log;
        }
      });
    }
  }

  /// Version 1 stored lastPeriod, lengths and the latest period days only.
  void _applyLegacy(Map<String, dynamic> m) {
    cycleLength = _clampInt(m['cycleLength'], 20, 45, 28);
    periodLength = _clampInt(m['periodLength'], 2, 10, 5);
    for (final s in (m['periodDays'] as List? ?? const [])) {
      final d = DateTime.tryParse(s.toString());
      if (d != null) _periodDays.add(dayKey(dateOnly(d)));
    }
    final last = DateTime.tryParse((m['lastPeriod'] ?? '').toString());
    if (last != null) _periodDays.add(dayKey(dateOnly(last)));
    onboarded = _periodDays.isNotEmpty;
  }

  static int _clampInt(Object? v, int lo, int hi, int fallback) {
    final n = v is num ? v.toInt() : int.tryParse('$v');
    if (n == null) return fallback;
    return n.clamp(lo, hi);
  }

  void _changed() {
    _recompute();
    notifyListeners();
    _storage.write(toJsonString());
  }

  // ======================================================================
  // Mutations
  // ======================================================================

  bool isPeriodDay(DateTime d) => _periodDays.contains(dayKey(d));

  void togglePeriodDay(DateTime date) {
    final k = dayKey(dateOnly(date));
    if (!_periodDays.add(k)) _periodDays.remove(k);
    onboarded = true;
    _changed();
  }

  /// Marks the first [effectivePeriodLength] days starting at [date] as
  /// period days (never beyond today).
  void startPeriod(DateTime date) {
    final start = dateOnly(date);
    final end = today();
    for (var i = 0; i < effectivePeriodLength; i++) {
      final d = addDays(start, i);
      if (d.isAfter(end)) break;
      _periodDays.add(dayKey(d));
    }
    onboarded = true;
    _changed();
  }

  void removePeriodDay(DateTime date) {
    _periodDays.remove(dayKey(dateOnly(date)));
    _changed();
  }

  DayLog? logFor(DateTime d) => _logs[dayKey(d)];

  void setLog(DateTime date, DayLog log) {
    final k = dayKey(dateOnly(date));
    if (log.isEmpty) {
      _logs.remove(k);
    } else {
      _logs[k] = log;
    }
    _changed();
  }

  void setCycleLength(int v) {
    cycleLength = v.clamp(20, 45);
    _changed();
  }

  void setPeriodLength(int v) {
    periodLength = v.clamp(2, 10);
    _changed();
  }

  /// Turns pregnancy mode on. [lmp] is the first day of the last period.
  /// Returns false for a date in the future or more than ~10 months ago.
  bool startPregnancy(DateTime lmp) {
    final d = dateOnly(lmp);
    final age = daysBetween(d, today());
    if (age < 0 || age > 300) return false;
    pregnancyLmp = d;
    _changed();
    return true;
  }

  /// Same, from an expected due date.
  bool startPregnancyFromDueDate(DateTime due) =>
      startPregnancy(addDays(dateOnly(due), -280));

  void endPregnancy() {
    pregnancyLmp = null;
    _changed();
  }

  void setLearn(bool v) {
    learnFromHistory = v;
    _changed();
  }

  void setThemeMode(String name) {
    themeModeName = name;
    _changed();
  }

  void completeOnboarding({
    required DateTime? lastPeriodStart,
    required int cycle,
    required int period,
  }) {
    cycleLength = cycle.clamp(20, 45);
    periodLength = period.clamp(2, 10);
    if (lastPeriodStart != null) {
      startPeriod(lastPeriodStart);
    } else {
      onboarded = true;
      _changed();
    }
  }

  Future<void> clearAll() async {
    _reset();
    _recompute();
    notifyListeners();
    await _storage.clear();
  }

  // ======================================================================
  // Derived data
  // ======================================================================

  List<PeriodRun> get runs => _runs;
  List<int> get cycleLengths => _cycleLengths;
  bool get hasData => _runs.isNotEmpty;
  DateTime? get lastStart => _runs.isEmpty ? null : _runs.last.start;

  ThemeMode get themeMode {
    switch (themeModeName) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  /// Statistical estimate of the next cycle length (see [CyclePredictor]).
  CyclePrediction get prediction => CyclePredictor.predict(
        learnFromHistory ? _cycleLengths : const [],
        prior: cycleLength,
      );

  /// True once there is enough history for the range to mean something.
  bool get hasRange => learnFromHistory && _cycleLengths.length >= 2;

  int get effectiveCycleLength => hasRange ? prediction.center : cycleLength;

  /// Likely window for the next period start (about 80% confidence).
  DateTimeRange? get nextPeriodRange {
    final s = lastStart;
    if (s == null || !hasRange) return null;
    final p = prediction;
    return DateTimeRange(start: addDays(s, p.low), end: addDays(s, p.high));
  }

  List<HealthFlag> get healthFlags => pregnant
      ? const []
      : CyclePredictor.flags(_cycleLengths, daysLate: daysLate);

  // ---- pregnancy mode ---------------------------------------------------

  bool get pregnant => pregnancyLmp != null;

  /// Whole days since the first day of the last period (gestational age).
  int get pregnancyDays =>
      pregnancyLmp == null ? 0 : daysBetween(pregnancyLmp!, today());

  int get pregnancyWeek => pregnancyDays ~/ 7;
  int get pregnancyDayOfWeek => pregnancyDays % 7;

  /// Estimated due date: 280 days after the last period began.
  DateTime? get dueDate =>
      pregnancyLmp == null ? null : addDays(pregnancyLmp!, 280);

  int get trimester {
    final w = pregnancyWeek;
    return w < 14 ? 1 : (w < 28 ? 2 : 3);
  }

  double get pregnancyProgress => (pregnancyDays / 280).clamp(0.0, 1.0);

  /// Past about 42 weeks the mode probably needs turning off.
  bool get pregnancyOverdue => pregnancyDays > 294;

  int get effectivePeriodLength {
    if (learnFromHistory) {
      final t = today();
      final done = _runs.where((r) => daysBetween(r.end, t) > 1).toList();
      if (done.length >= 2) {
        final recent = done.length > 6 ? done.sublist(done.length - 6) : done;
        final avg =
            recent.map((r) => r.length).reduce((a, b) => a + b) / recent.length;
        return avg.round().clamp(2, 10);
      }
    }
    return periodLength;
  }

  DateTime? get nextPeriodStart {
    if (pregnant) return null;
    final s = lastStart;
    return s == null ? null : addDays(s, effectiveCycleLength);
  }

  DateTime? get nextOvulation {
    final n = nextPeriodStart;
    return n == null ? null : addDays(n, -15);
  }

  DateTimeRange? get nextFertileWindow {
    final o = nextOvulation;
    return o == null
        ? null
        : DateTimeRange(start: addDays(o, -5), end: addDays(o, 1));
  }

  /// 1-based day of the current cycle, or 0 when nothing is logged.
  int get cycleDay {
    final s = lastStart;
    if (s == null) return 0;
    final d = daysBetween(s, today()) + 1;
    return d < 1 ? 0 : d;
  }

  /// Days until the next period; negative when it is late.
  int? get daysUntilNext {
    final n = nextPeriodStart;
    return n == null ? null : daysBetween(today(), n);
  }

  int get daysLate {
    final d = daysUntilNext;
    return (d != null && d < 0) ? -d : 0;
  }

  Phase get phase {
    final s = lastStart;
    if (s == null || pregnant) return Phase.none;
    final day = cycleDay;
    if (day == 0) return Phase.none;
    if (isPeriodDay(today()) || day <= effectivePeriodLength) {
      return Phase.period;
    }
    if (daysLate > 0) return Phase.late;
    final ov = effectiveCycleLength - 14;
    if (day == ov) return Phase.ovulation;
    if (day >= ov - 5 && day <= ov + 1) return Phase.fertile;
    if (day < ov) return Phase.follicular;
    return Phase.luteal;
  }

  /// 0..1 progress through the current cycle (never above 1).
  double get cycleProgress {
    final day = cycleDay;
    if (day == 0) return 0;
    return (day / effectiveCycleLength).clamp(0.0, 1.0);
  }

  DayKind kindOf(DateTime date) {
    final k = dayKey(dateOnly(date));
    if (_periodDays.contains(k)) return DayKind.period;
    if (_predictedPeriod.contains(k)) return DayKind.predictedPeriod;
    if (_ovulation.contains(k)) return DayKind.ovulation;
    if (_fertile.contains(k)) return DayKind.fertile;
    return DayKind.none;
  }

  // ---- statistics ------------------------------------------------------

  double? get averageCycle => _cycleLengths.isEmpty
      ? null
      : _cycleLengths.reduce((a, b) => a + b) / _cycleLengths.length;

  double? get averagePeriod => _runs.isEmpty
      ? null
      : _runs.map((r) => r.length).reduce((a, b) => a + b) / _runs.length;

  int? get shortestCycle => _cycleLengths.isEmpty
      ? null
      : _cycleLengths.reduce((a, b) => a < b ? a : b);

  int? get longestCycle => _cycleLengths.isEmpty
      ? null
      : _cycleLengths.reduce((a, b) => a > b ? a : b);

  /// Spread (longest - shortest) of the logged cycles, null if < 3 cycles.
  String? get regularity {
    if (_cycleLengths.length < 3) return null;
    final spread = longestCycle! - shortestCycle!;
    if (spread <= 4) return 'Very regular';
    if (spread <= 8) return 'Fairly regular';
    return 'Irregular';
  }

  Map<String, int> get symptomCounts {
    final out = <String, int>{};
    for (final l in _logs.values) {
      for (final s in l.symptoms) {
        out[s] = (out[s] ?? 0) + 1;
      }
    }
    return out;
  }

  Map<String, int> get moodCounts {
    final out = <String, int>{};
    for (final l in _logs.values) {
      if (l.mood != null) out[l.mood!] = (out[l.mood!] ?? 0) + 1;
    }
    return out;
  }

  int get loggedDays => _logs.length;

  // ---- recompute ---------------------------------------------------------

  void _recompute() {
    final dates = _periodDays.map(parseDayKey).whereType<DateTime>().toList()
      ..sort();

    _runs = [];
    DateTime? runStart;
    DateTime? prev;
    var len = 0;
    for (final d in dates) {
      if (prev != null && daysBetween(prev, d) == 1) {
        len++;
      } else {
        if (runStart != null) _runs.add(PeriodRun(runStart, len));
        runStart = d;
        len = 1;
      }
      prev = d;
    }
    if (runStart != null) _runs.add(PeriodRun(runStart, len));

    _cycleLengths = [];
    for (var i = 1; i < _runs.length; i++) {
      final gap = daysBetween(_runs[i - 1].start, _runs[i].start);
      if (gap >= 15 && gap <= 60) _cycleLengths.add(gap);
    }

    _predictedPeriod.clear();
    _fertile.clear();
    _ovulation.clear();
    if (_runs.isEmpty || pregnancyLmp != null) return;

    void addOvulation(DateTime ov) {
      _ovulation.add(dayKey(ov));
      for (var i = -5; i <= 1; i++) {
        if (i != 0) _fertile.add(dayKey(addDays(ov, i)));
      }
    }

    // History: ovulation inferred from each real next period.
    for (var i = 1; i < _runs.length; i++) {
      final gap = daysBetween(_runs[i - 1].start, _runs[i].start);
      if (gap >= 15 && gap <= 60) addOvulation(addDays(_runs[i].start, -15));
    }

    final t = today();
    final cycle = effectiveCycleLength;
    final period = effectivePeriodLength;
    final last = _runs.last.start;

    // Rest of the current period.
    for (var i = 0; i < period; i++) {
      final d = addDays(last, i);
      if (d.isAfter(t)) _predictedPeriod.add(dayKey(d));
    }

    // Next few cycles.
    for (var k = 1; k <= 6; k++) {
      final start = addDays(last, cycle * k);
      addOvulation(addDays(start, -15));
      for (var i = 0; i < period; i++) {
        final d = addDays(start, i);
        if (!d.isBefore(t)) _predictedPeriod.add(dayKey(d));
      }
    }
  }
}
