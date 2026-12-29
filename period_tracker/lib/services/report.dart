import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/day_log.dart';
import 'cycle_store.dart';

/// Optional artwork and fonts for the report. Without them the report still
/// works, it just uses the plain built-in font and no mascot.
class ReportAssets {
  const ReportAssets({this.mascot, this.regular, this.bold});
  final Uint8List? mascot;
  final ByteData? regular;
  final ByteData? bold;

  static const none = ReportAssets();
}

/// Loads Dot and the Nunito font from the app bundle.
Future<ReportAssets> loadReportAssets() async {
  try {
    final mascot = (await rootBundle.load('assets/icon/foreground.png'))
        .buffer
        .asUint8List();
    final regular = await rootBundle.load('assets/fonts/Nunito_400Regular.ttf');
    final bold = await rootBundle.load('assets/fonts/Nunito_700Bold.ttf');
    return ReportAssets(mascot: mascot, regular: regular, bold: bold);
  } catch (_) {
    return ReportAssets.none;
  }
}

const _ink = PdfColor.fromInt(0xFF3B2340);
const _rose = PdfColor.fromInt(0xFFEF5B86);
const _plum = PdfColor.fromInt(0xFFB36AD6);
const _lavender = PdfColor.fromInt(0xFF9B8CFF);
const _mint = PdfColor.fromInt(0xFF3CC7AE);
const _gold = PdfColor.fromInt(0xFFFFB84D);
const _muted = PdfColor.fromInt(0xFF7A6B80);
const _cream = PdfColor.fromInt(0xFFFFF7F6);
const _blush = PdfColor.fromInt(0xFFFFE3EB);
const _line = PdfColor.fromInt(0xFFF6CFDB);

/// Builds a one-to-two page summary the user can show a doctor.
///
/// It is made on the phone from local data and goes nowhere unless the user
/// shares it from the system share sheet.
Future<Uint8List> buildDoctorReport(
  CycleStore s, {
  DateTime? now,
  ReportAssets assets = ReportAssets.none,
}) async {
  final generated = now ?? DateTime.now();
  final df = DateFormat('MMM d, yyyy');
  final doc = pw.Document(title: 'Cycle summary', author: 'Period Tracker');

  final theme = (assets.regular != null && assets.bold != null)
      ? pw.ThemeData.withFont(
          base: pw.Font.ttf(assets.regular!),
          bold: pw.Font.ttf(assets.bold!),
        )
      : pw.ThemeData.withFont();
  final mascot = assets.mascot == null ? null : pw.MemoryImage(assets.mascot!);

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

  pw.Widget hero() => pw.Container(
        padding: const pw.EdgeInsets.fromLTRB(22, 18, 18, 18),
        decoration: pw.BoxDecoration(
          borderRadius: pw.BorderRadius.circular(22),
          gradient: const pw.LinearGradient(
            colors: [_rose, _plum],
            begin: pw.Alignment.centerLeft,
            end: pw.Alignment.centerRight,
          ),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Cycle summary',
                      style: pw.TextStyle(
                          fontSize: 26,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white)),
                  pw.SizedBox(height: 4),
                  pw.Text('Created ${df.format(generated)}',
                      style: const pw.TextStyle(
                          fontSize: 11, color: PdfColors.white)),
                  pw.Text('From self-tracked data, kept on this phone',
                      style: const pw.TextStyle(
                          fontSize: 10, color: PdfColor.fromInt(0xFFFFE3EB))),
                ],
              ),
            ),
            if (mascot != null)
              pw.Container(
                width: 74,
                height: 74,
                decoration: const pw.BoxDecoration(
                    shape: pw.BoxShape.circle, color: PdfColors.white),
                padding: const pw.EdgeInsets.all(6),
                child: pw.Image(mascot, fit: pw.BoxFit.contain),
              ),
          ],
        ),
      );

  pw.Widget tile(String value, String label, PdfColor color) => pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          decoration: pw.BoxDecoration(
            borderRadius: pw.BorderRadius.circular(14),
            color: PdfColors.white,
            border: pw.Border.all(color: color, width: 1.2),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(value,
                  style: pw.TextStyle(
                      fontSize: 17,
                      fontWeight: pw.FontWeight.bold,
                      color: color)),
              pw.SizedBox(height: 2),
              pw.Text(label,
                  style: const pw.TextStyle(fontSize: 8.5, color: _muted)),
            ],
          ),
        ),
      );

  pw.Widget card(String title, PdfColor accent, List<pw.Widget> children) =>
      pw.Inseparable(
          child: pw.Container(
        margin: const pw.EdgeInsets.only(top: 12),
        padding: const pw.EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(16),
          border: pw.Border.all(color: _line, width: 1),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(children: [
              pw.Container(
                width: 9,
                height: 9,
                decoration:
                    pw.BoxDecoration(color: accent, shape: pw.BoxShape.circle),
              ),
              pw.SizedBox(width: 7),
              pw.Text(title,
                  style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: _ink)),
            ]),
            pw.SizedBox(height: 8),
            ...children,
          ],
        ),
      ));

  pw.Widget kv(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
        child:
            pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.SizedBox(
              width: 160,
              child: pw.Text(k,
                  style: const pw.TextStyle(fontSize: 10.5, color: _muted))),
          pw.Expanded(
              child: pw.Text(v,
                  style: pw.TextStyle(
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                      color: _ink))),
        ]),
      );

  pw.Widget bullet(String t, PdfColor c) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child:
            pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4, right: 8),
            child: pw.Container(
                width: 5,
                height: 5,
                decoration:
                    pw.BoxDecoration(color: c, shape: pw.BoxShape.circle)),
          ),
          pw.Expanded(
              child: pw.Text(t,
                  style: const pw.TextStyle(fontSize: 10.5, color: _ink))),
        ]),
      );

  final avgCycle =
      s.averageCycle == null ? '-' : '${s.averageCycle!.toStringAsFixed(0)} d';
  final avgPeriod = s.averagePeriod == null
      ? '-'
      : '${s.averagePeriod!.toStringAsFixed(0)} d';

  doc.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(34, 30, 34, 34),
        theme: theme,
        buildBackground: (ctx) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Container(color: _cream),
        ),
      ),
      header: (ctx) => ctx.pageNumber == 1
          ? pw.SizedBox()
          : pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Text('Cycle summary',
                  style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: _rose)),
            ),
      footer: (ctx) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Made with Period Tracker. Private, made on this phone.',
                style: const pw.TextStyle(fontSize: 8, color: _muted)),
            pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}',
                style: const pw.TextStyle(fontSize: 8, color: _muted)),
          ],
        ),
      ),
      build: (ctx) => [
        hero(),
        pw.SizedBox(height: 12),
        pw.Row(children: [
          tile('${runs.length}', 'Periods logged', _rose),
          pw.SizedBox(width: 8),
          tile(avgCycle, 'Average cycle', _lavender),
          pw.SizedBox(width: 8),
          tile(avgPeriod, 'Average period', _mint),
          pw.SizedBox(width: 8),
          tile(s.regularity ?? 'n/a', 'Regularity', _gold),
        ]),
        if (s.pregnant)
          card('Pregnancy', _mint, [
            kv('Gestational age',
                '${s.pregnancyWeek} weeks + ${s.pregnancyDayOfWeek} days'),
            kv('First day of last period', df.format(s.pregnancyLmp!)),
            kv('Estimated due date', df.format(s.dueDate!)),
          ]),
        card('Overview', _rose, [
          kv('Cycles measured', '${lengths.length}'),
          kv(
              'Shortest / longest cycle',
              lengths.isEmpty
                  ? 'not enough data'
                  : '${s.shortestCycle} / ${s.longestCycle} days'),
          if (s.hasRange && !s.pregnant)
            kv('Next period expected',
                '${df.format(s.nextPeriodStart!)} (likely ${df.format(s.nextPeriodRange!.start)} to ${df.format(s.nextPeriodRange!.end)})'),
        ]),
        if (s.healthFlags.isNotEmpty)
          card('Patterns worth mentioning', _gold, [
            for (final f in s.healthFlags)
              bullet('${f.title}. ${f.detail}', _gold),
          ]),
        card('Recent periods', _plum, [
          if (recentRuns.isEmpty)
            pw.Text('None logged yet.',
                style: const pw.TextStyle(fontSize: 10.5, color: _muted))
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                  fontSize: 10, fontWeight: pw.FontWeight.bold, color: _ink),
              cellStyle: const pw.TextStyle(fontSize: 10, color: _ink),
              headerDecoration: pw.BoxDecoration(
                  color: _blush, borderRadius: pw.BorderRadius.circular(8)),
              oddRowDecoration: const pw.BoxDecoration(color: _cream),
              border: null,
              cellAlignment: pw.Alignment.centerLeft,
              headerAlignment: pw.Alignment.centerLeft,
              cellPadding:
                  const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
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
        ]),
        if (topSymptoms.isNotEmpty)
          card('Most logged symptoms', _mint, [
            for (final e in topSymptoms)
              bullet('${sym(e.key)}: ${e.value} day${e.value == 1 ? '' : 's'}',
                  _mint),
          ]),
        if (topMoods.isNotEmpty)
          card('Most logged moods', _lavender, [
            for (final e in topMoods)
              bullet('${mood(e.key)}: ${e.value} day${e.value == 1 ? '' : 's'}',
                  _lavender),
          ]),
        pw.SizedBox(height: 14),
        pw.Text(
          'Prediction method: a weighted average of recent cycles with '
          'outliers ignored (${pred.used} cycles used, '
          '${pred.ignored} ignored). It is an estimate, not a diagnosis.',
          style: const pw.TextStyle(fontSize: 8.5, color: _muted),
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
