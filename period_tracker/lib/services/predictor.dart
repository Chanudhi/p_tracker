import 'dart:math' as math;

/// How sure the app is about its next-period estimate.
enum Confidence { learning, low, medium, high }

class CyclePrediction {
  const CyclePrediction({
    required this.mean,
    required this.sd,
    required this.center,
    required this.low,
    required this.high,
    required this.confidence,
    required this.used,
    required this.ignored,
  });

  /// Best estimate of the cycle length, in days (fractional).
  final double mean;

  /// Predictive standard deviation: how much the next cycle may wander.
  final double sd;

  /// [mean] rounded to a whole day, clamped to a sane range.
  final int center;

  /// About 80% of the time the next cycle length lands in [low]..[high].
  final int low;
  final int high;

  final Confidence confidence;

  /// Number of logged cycles that fed the estimate.
  final int used;

  /// Cycles skipped as outliers (illness, travel, a missed log...).
  final int ignored;
}

class HealthFlag {
  const HealthFlag(this.title, this.detail);
  final String title;
  final String detail;
}

/// A small statistical predictor. Per person there are only a handful of
/// cycles, far too few to train a machine-learning model, so this uses
/// well-understood statistics that run instantly on the phone:
///
///  1. **Outlier trimming.** A cycle far from the median (by the median
///     absolute deviation) is ignored so one odd cycle does not skew things.
///  2. **Recency weighting.** Newer cycles count more (weight 0.85 per cycle
///     of age) because cycles drift over time.
///  3. **Bayesian shrinkage.** The estimate starts from the user's own
///     setting (default 28 days) with the weight of about one cycle, then moves
///     towards the personal average as data comes in. A new user therefore
///     gets sensible predictions on day one.
///  4. **Predictive range.** Spread is estimated the same way and widened a
///     little for uncertainty, giving an 80% range such as "Jan 24 to 27".
///
/// Everything here is pure Dart and nothing leaves the device.
class CyclePredictor {
  CyclePredictor._();

  static const _priorStrength = 1.0; // pseudo-cycles behind the prior mean
  static const _priorVarWeight = 1.0; // pseudo-cycles behind the prior spread
  static const _priorSd = 3.5;
  static const _decay = 0.85;
  static const _window = 12;
  static const _z80 = 1.2816; // 80% two-sided normal quantile

  static CyclePrediction predict(List<int> lengths, {required int prior}) {
    var xs = lengths.length > _window
        ? lengths.sublist(lengths.length - _window)
        : List<int>.from(lengths);
    var ignored = 0;

    // 1. Outlier trimming (needs enough data to know what "normal" is).
    if (xs.length >= 4) {
      final m = _median(xs.map((e) => e.toDouble()).toList());
      final mad = _median(xs.map((e) => (e - m).abs()).toList());
      final limit = math.max(7.0, 3 * 1.4826 * mad);
      final kept = xs.where((e) => (e - m).abs() <= limit).toList();
      ignored = xs.length - kept.length;
      xs = kept;
    }

    // 2. Recency weights: newest cycle has weight 1.
    final w = <double>[
      for (var i = 0; i < xs.length; i++)
        math.pow(_decay, xs.length - 1 - i) as double,
    ];
    final sw = w.fold<double>(0, (a, b) => a + b);
    var swx = 0.0;
    for (var i = 0; i < xs.length; i++) {
      swx += w[i] * xs[i];
    }

    // 3. Bayesian shrinkage towards the user's setting.
    final mean = (_priorStrength * prior + swx) / (_priorStrength + sw);
    var ss = 0.0;
    for (var i = 0; i < xs.length; i++) {
      ss += w[i] * math.pow(xs[i] - mean, 2);
    }
    final variance =
        (_priorVarWeight * _priorSd * _priorSd + ss) / (_priorVarWeight + sw);
    final sd = math.sqrt(variance * (1 + 1 / (_priorStrength + sw)));

    // 4. Range and confidence.
    final center = mean.round().clamp(20, 45);
    final low = (mean - _z80 * sd).floor().clamp(18, center);
    final high = (mean + _z80 * sd).ceil().clamp(center, 60);

    final Confidence conf;
    if (xs.length < 2) {
      conf = Confidence.learning;
    } else if (sd <= 2.2) {
      conf = Confidence.high;
    } else if (sd <= 3.6) {
      conf = Confidence.medium;
    } else {
      conf = Confidence.low;
    }

    return CyclePrediction(
      mean: mean,
      sd: sd,
      center: center,
      low: low,
      high: high,
      confidence: conf,
      used: xs.length,
      ignored: ignored,
    );
  }

  /// Plain-language notes worth showing to the user. These are not
  /// diagnoses; they only point out patterns worth mentioning to a doctor.
  static List<HealthFlag> flags(List<int> lengths, {int daysLate = 0}) {
    final out = <HealthFlag>[];
    final recent =
        lengths.length > 6 ? lengths.sublist(lengths.length - 6) : lengths;

    if (daysLate >= 14) {
      out.add(HealthFlag(
        'Your period is $daysLate days late',
        'This can happen with stress, travel or illness. If you could be '
            'pregnant, take a test. If it keeps happening, talk to a doctor.',
      ));
    }
    if (recent.length >= 3) {
      final avg = recent.reduce((a, b) => a + b) / recent.length;
      final spread = recent.reduce(math.max) - recent.reduce(math.min);
      if (avg < 21) {
        out.add(const HealthFlag('Your cycles are short',
            'Cycles under 21 days are worth mentioning to a doctor.'));
      } else if (avg > 35) {
        out.add(const HealthFlag('Your cycles are long',
            'Cycles over 35 days are worth mentioning to a doctor.'));
      }
      if (spread > 20) {
        out.add(const HealthFlag(
            'Your cycle length varies a lot',
            'Your cycles differ by more than 3 weeks. A doctor can check '
                'whether anything is behind it.'));
      }
    }
    return out;
  }

  static double _median(List<double> v) {
    final s = [...v]..sort();
    final n = s.length;
    return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
  }
}
