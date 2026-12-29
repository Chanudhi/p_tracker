// Writes a sample report to the path in env PREVIEW_OUT for eyeballing.
// Run: PREVIEW_OUT=out.pdf flutter test tool/preview_report_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracker/models/day_log.dart';
import 'package:period_tracker/services/cycle_store.dart';
import 'package:period_tracker/services/report.dart';
import 'package:period_tracker/services/storage.dart';
import 'package:period_tracker/utils/date_utils.dart';

ByteData _bd(String p) => ByteData.sublistView(File(p).readAsBytesSync());

void main() {
  test('write sample report', () async {
    final s = CycleStore(storage: MemoryStorage());
    await s.load();
    final t = today();
    for (var i = 0; i < 8; i++) {
      final start = addDays(t, -(28 * (8 - i)) - (i % 3));
      for (var d = 0; d < 5; d++) {
        s.togglePeriodDay(addDays(start, d));
      }
    }
    s.setLog(addDays(t, -3), const DayLog(mood: 'happy', symptoms: {'cramps', 'bloating'}));
    s.setLog(addDays(t, -2), const DayLog(mood: 'tired', symptoms: {'cramps', 'fatigue'}));
    final assets = ReportAssets(
      mascot: File('assets/icon/foreground.png').readAsBytesSync(),
      regular: _bd('assets/fonts/Nunito_400Regular.ttf'),
      bold: _bd('assets/fonts/Nunito_700Bold.ttf'),
    );
    final bytes = await buildDoctorReport(s, assets: assets);
    File(Platform.environment['PREVIEW_OUT']!).writeAsBytesSync(bytes);
  });
}
