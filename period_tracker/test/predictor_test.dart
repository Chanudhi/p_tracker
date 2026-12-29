import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracker/services/predictor.dart';

void main() {
  test('no history falls back to the prior with a wide range', () {
    final p = CyclePredictor.predict(const [], prior: 28);
    expect(p.center, 28);
    expect(p.confidence, Confidence.learning);
    expect(p.high - p.low, greaterThanOrEqualTo(6));
  });

  test('range narrows and confidence rises as cycles stay regular', () {
    final few = CyclePredictor.predict(const [30, 30], prior: 28);
    final many =
        CyclePredictor.predict(const [30, 30, 30, 30, 30, 30], prior: 28);
    expect(many.center, 30);
    expect(many.sd, lessThan(few.sd));
    expect(many.high - many.low, lessThan(few.high - few.low));
    expect(many.confidence, Confidence.high);
  });

  test('personal average wins over the prior with enough data', () {
    final p = CyclePredictor.predict(List.filled(8, 33), prior: 28);
    expect(p.center, closeTo(33, 1));
  });

  test('one odd cycle is ignored as an outlier', () {
    final plain = CyclePredictor.predict(const [28, 29, 28, 28, 29], prior: 28);
    final odd = CyclePredictor.predict(const [28, 29, 28, 52, 29], prior: 28);
    expect(odd.ignored, 1);
    expect((odd.mean - plain.mean).abs(), lessThan(1));
  });

  test('recent cycles count more than old ones', () {
    final drifting =
        CyclePredictor.predict(const [26, 26, 26, 30, 30, 30], prior: 28);
    expect(drifting.mean, greaterThan(28));
  });

  test('irregular cycles give a wide range and low confidence', () {
    final p = CyclePredictor.predict(const [22, 35, 26, 40, 24, 38], prior: 28);
    expect(p.confidence, anyOf(Confidence.low, Confidence.medium));
    expect(p.high - p.low, greaterThan(8));
  });

  test('range always contains the centre', () {
    for (final l in [
      const <int>[],
      const [28],
      const [20, 45, 21, 44],
      List.filled(12, 28),
    ]) {
      final p = CyclePredictor.predict(l, prior: 28);
      expect(p.low, lessThanOrEqualTo(p.center));
      expect(p.high, greaterThanOrEqualTo(p.center));
    }
  });

  test('health flags', () {
    expect(CyclePredictor.flags(const [28, 28, 29]), isEmpty);
    expect(CyclePredictor.flags(const [19, 20, 18]), hasLength(1));
    expect(CyclePredictor.flags(const [40, 38, 39]), hasLength(1));
    expect(CyclePredictor.flags(const [28], daysLate: 16), hasLength(1));
    expect(CyclePredictor.flags(const [21, 45, 25]), isNotEmpty);
  });
}
