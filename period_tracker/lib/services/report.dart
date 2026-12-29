import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/day_log.dart';
import 'cycle_store.dart';

/// Builds a one-to-two page summary the user can show a doctor.
///
/// It is made on the phone from local data and goes nowhere unless the user
/// shares it from the system share sheet.
Future<Uint8List> buildDoctorReport(CycleStore s, {DateTime? now}) async {
  final generated = now ?? DateTime.now();
  final df = DateFormat('MMM d, yyyy');
  final doc = pw.Document(
    title: 'Cycle summary',
    author: 'Period Tracker',
  );

  const ink = PdfColor.fromInt(0xFF3B2340);
  const rose = PdfColor.fromInt(0xFFEF5B86);
  const muted = PdfColor.fromInt(0xFF7A6B80);

  pw.Widget h(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
        child: pw.Text(t,
            style: pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold, color: rose)),
      );

  pw.Widget kv(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(children: [
          pw.SizedBox(
              width: 170,
              child: pw.Text(k, style: const pw.TextStyle(color: muted))),
          pw.Expanded(
              child: pw.Text(v,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
        ]),
      );

  final lengths = s.cycleLengths;
  final runs = s.runs;
  final pred = s.prediction;

  String sym(String id) => symptomById(id)?.label ?? id;
  String mood(String id) => moodById(id)?.label ?? id;

  final topSymptoms = (s.symptomCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value)))
      .take(6);
  final topMoods = (s.moodCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value)))
      .take(4);

  final recentRuns = runs.length > 12 ? runs.sublist(runs.length - 12) : runs;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      theme: pw.ThemeData.withFont(),
      build: (ctx) => [
        pw.Text('Cycle summary',
            style: pw.TextStyle(
                fontSize: 24, fontWeight: pw.FontWeight.bold, color: ink)),
        pw.Text('Created ${df.format(generated)} from self-tracked data',
            style: const pw.TextStyle(color: muted)),
        if (s.pregnant) ...[
          h('Pregnancy'),
          kv('Gestational age',
              '${s.pregnancyWeek} weeks + ${s.pregnancyDayOfWeek} days'),
          kv('First day of last period', df.format(s.pregnancyLmp!)),
          kv('Estimated due date', df.format(s.dueDate!)),
        ],
        h('Overview'),
        kv('Periods logged', '${runs.length}'),
        kv('Cycles measured', '${lengths.length}'),
        kv(
            'Average cycle length',
            s.averageCycle == null
                ? 'not enough data'
                : '${s.averageCycle!.toStringAsFixed(1)} days'),
        kv(
            'Shortest / longest cycle',
            lengths.isEmpty
                ? 'not enough data'
                : '${s.shortestCycle} / ${s.longestCycle} days'),
        kv(
            'Average period length',
            s.averagePeriod == null
                ? 'not enough data'
                : '${s.averagePeriod!.toStringAsFixed(1)} days'),
        kv('Regularity', s.regularity ?? 'needs 3 or more cycles'),
        if (s.hasRange && !s.pregnant)
          kv('Next period expected',
              '${df.format(s.nextPeriodStart!)} (likely ${df.format(s.nextPeriodRange!.start)} to ${df.format(s.nextPeriodRange!.end)})'),
        if (s.healthFlags.isNotEmpty) ...[
          h('Patterns worth mentioning'),
          for (final f in s.healthFlags)
            pw.Bullet(text: '${f.title}. ${f.detail}'),
        ],
        h('Recent periods'),
        if (recentRuns.isEmpty)
          pw.Text('None logged yet.', style: const pw.TextStyle(color: muted))
        else
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration:
                const pw.BoxDecoration(color: PdfColor.fromInt(0xFFFFE3EB)),
            cellAlignment: pw.Alignment.centerLeft,
            headers: ['Started', 'Period length', 'Cycle before'],
            data: [
              for (var i = 0; i < recentRuns.length; i++)
                [
                  df.format(recentRuns[i].start),
                  '${recentRuns[i].length} days',
                  _cycleBefore(runs, recentRuns[i]),
                ],
            ],
          ),
        if (topSymptoms.isNotEmpty) ...[
          h('Most logged symptoms'),
          for (final e in topSymptoms)
            pw.Bullet(
                text:
                    '${sym(e.key)}: ${e.value} day${e.value == 1 ? '' : 's'}'),
        ],
        if (topMoods.isNotEmpty) ...[
          h('Most logged moods'),
          for (final e in topMoods)
            pw.Bullet(
                text:
                    '${mood(e.key)}: ${e.value} day${e.value == 1 ? '' : 's'}'),
        ],
        pw.SizedBox(height: 18),
        pw.Text(
          'Prediction method: a weighted average of recent cycles with '
          'outliers ignored (${pred.used} cycles used, '
          '${pred.ignored} ignored). It is an estimate, not a diagnosis.',
          style: const pw.TextStyle(fontSize: 9, color: muted),
        ),
      ],
    ),
  );
  return doc.save();
}

String _cycleBefore(List<PeriodRun> runs, PeriodRun r) {
  final i = runs.indexOf(r);
  if (i <= 0) return '-';
  final gap = r.start.difference(runs[i - 1].start).inDays;
  return '$gap days';
}
