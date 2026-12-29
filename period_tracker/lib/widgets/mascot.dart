import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/cycle_store.dart';
import '../theme/app_theme.dart';

enum MascotMood { happy, cozy, sparkle, sleepy, worried, wave }

MascotMood mascotMoodFor(Phase p) {
  switch (p) {
    case Phase.period:
      return MascotMood.cozy;
    case Phase.fertile:
    case Phase.ovulation:
      return MascotMood.sparkle;
    case Phase.luteal:
      return MascotMood.sleepy;
    case Phase.late:
      return MascotMood.worried;
    case Phase.follicular:
      return MascotMood.happy;
    case Phase.none:
      return MascotMood.wave;
  }
}

/// "Dot" - the friendly 3D-style droplet who lives in the app. It is drawn
/// with a [CustomPainter] using layered gradients, rim light, inner shadow
/// and glossy highlights so it reads as a soft vinyl toy, with no image
/// assets. It breathes, blinks, and jumps with squash-and-stretch when tapped.
class Mascot extends StatefulWidget {
  const Mascot({
    super.key,
    this.mood = MascotMood.happy,
    this.size = 120,
    this.color = AppColors.rose,
    this.animate = true,
  });

  final MascotMood mood;
  final double size;
  final Color color;
  final bool animate;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  late final AnimationController _jump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void didUpdateWidget(Mascot old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_c.isAnimating) _c.repeat();
    if (!widget.animate && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    _jump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Dot the mascot. Tap to say hi.',
      image: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.animate ? () => _jump.forward(from: 0) : null,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_c, _jump]),
              builder: (context, _) => CustomPaint(
                painter: _MascotPainter(
                  t: _c.value,
                  jump: _jump.isAnimating ? _jump.value : 0,
                  mood: widget.mood,
                  color: widget.color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  _MascotPainter({
    required this.t,
    required this.jump,
    required this.mood,
    required this.color,
  });

  final double t; // 0..1 looping
  final double jump; // 0..1 while hopping, else 0
  final MascotMood mood;
  final Color color;

  static const _ink = Color(0xFF3B2340);

  Path _bodyPath(double s) => Path()
    ..moveTo(s * 0.5, s * 0.06)
    ..cubicTo(s * 0.5, s * 0.06, s * 0.14, s * 0.42, s * 0.14, s * 0.62)
    ..cubicTo(s * 0.14, s * 0.82, s * 0.30, s * 0.90, s * 0.5, s * 0.90)
    ..cubicTo(s * 0.70, s * 0.90, s * 0.86, s * 0.82, s * 0.86, s * 0.62)
    ..cubicTo(s * 0.86, s * 0.42, s * 0.5, s * 0.06, s * 0.5, s * 0.06)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final breathe = math.sin(t * 2 * math.pi);
    final hop = math.sin(jump * math.pi); // 0 -> 1 -> 0
    final lift = hop * s * 0.16;

    // Squash and stretch: stretch on take-off, squash on landing.
    var sy = 1 + 0.025 * breathe;
    if (jump > 0 && jump < 0.25) sy += 0.07 * math.sin(jump / 0.25 * math.pi);
    if (jump > 0.8) sy -= 0.11 * math.sin((jump - 0.8) / 0.2 * math.pi);
    final sx = 1 / math.sqrt(sy);

    // Ground shadow (stays on the floor, shrinks as Dot rises).
    final shrink = 1 - hop * 0.35;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.5, s * 0.935),
        width: s * 0.46 * shrink * sx,
        height: s * 0.06 * shrink,
      ),
      Paint()
        ..color = Colors.black.withAlpha((46 * shrink).round())
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.018),
    );

    canvas.save();
    canvas.translate(s * 0.5, s * 0.90 - lift);
    canvas.scale(sx, sy);
    canvas.translate(-s * 0.5, -s * 0.90);

    _limbs(canvas, s);
    _body(canvas, s);
    _face(canvas, s);
    _bow(canvas, s);
    _accessories(canvas, s, behind: false);

    canvas.restore();
  }

  void _limbs(Canvas canvas, double s) {
    final deep = Color.lerp(color, Colors.black, 0.18)!;
    final mid = Color.lerp(color, Colors.black, 0.04)!;

    // Feet.
    for (final x in [0.36, 0.64]) {
      final r = Rect.fromCenter(
        center: Offset(s * x, s * 0.895),
        width: s * 0.17,
        height: s * 0.09,
      );
      canvas.drawOval(
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.5),
            colors: [mid, deep],
          ).createShader(r),
      );
    }

    // Arms (the right one waves in the wave mood).
    final wiggle = math.sin(t * 2 * math.pi) * 0.05;
    final wave = -0.95 + math.sin(t * 2 * math.pi * 3) * 0.3;
    for (final side in [-1.0, 1.0]) {
      final raised = mood == MascotMood.wave && side > 0;
      canvas.save();
      canvas.translate(s * (0.5 + side * 0.335), s * 0.66);
      canvas.rotate(raised ? wave : side * (0.7 + wiggle));
      final r = Rect.fromCenter(
        center: Offset(side * s * 0.045, 0),
        width: s * 0.17,
        height: s * 0.085,
      );
      canvas.drawOval(
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.2, -0.6),
            colors: [Color.lerp(color, Colors.white, 0.15)!, deep],
          ).createShader(r),
      );
      canvas.restore();
    }
  }

  void _body(Canvas canvas, double s) {
    final path = _bodyPath(s);
    final rect = Rect.fromLTWH(0, 0, s, s);
    final light = Color.lerp(color, Colors.white, 0.55)!;
    final deep = Color.lerp(color, Colors.black, 0.22)!;

    // 1) Base: radial gradient lit from the top-left.
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 1.05,
          colors: [light, color, deep],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    // Everything below is clipped to the body.
    canvas.save();
    canvas.clipPath(path);

    // 2) Bounce light along the lower-right edge (the "3D" rim).
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.07
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.03)
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.transparent,
            Colors.transparent,
            Color.lerp(color, Colors.white, 0.6)!.withAlpha(170),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );

    // 3) Soft inner shadow on the lower-left so the belly feels round.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.30, s * 0.86),
        width: s * 0.5,
        height: s * 0.24,
      ),
      Paint()
        ..color = deep.withAlpha(90)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.04),
    );
    canvas.restore();

    // 4) Glossy highlights: a soft long streak plus sharp specular dots.
    final streak = Path()
      ..moveTo(s * 0.29, s * 0.50)
      ..quadraticBezierTo(s * 0.27, s * 0.38, s * 0.40, s * 0.27)
      ..quadraticBezierTo(s * 0.33, s * 0.40, s * 0.35, s * 0.52)
      ..close();
    canvas.drawPath(
      streak,
      Paint()
        ..color = Colors.white.withAlpha(150)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.006),
    );
    canvas.drawCircle(Offset(s * 0.43, s * 0.20), s * 0.018,
        Paint()..color = Colors.white.withAlpha(190));
    canvas.drawCircle(Offset(s * 0.70, s * 0.78), s * 0.014,
        Paint()..color = Colors.white.withAlpha(110));

    // 5) Thin darker outline for a toy-like, cartoon edge.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008
        ..color = deep.withAlpha(70),
    );
  }

  void _bow(Canvas canvas, double s) {
    final c = Offset(s * 0.60, s * 0.155);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(0.35 + math.sin(t * 2 * math.pi) * 0.03);
    final w = s * 0.085;
    for (final side in [-1.0, 1.0]) {
      final p = Path()
        ..moveTo(0, 0)
        ..cubicTo(side * w * 0.8, -w * 1.1, side * w * 2.1, -w * 0.9,
            side * w * 1.9, 0)
        ..cubicTo(side * w * 2.1, w * 0.9, side * w * 0.8, w * 1.1, 0, 0)
        ..close();
      final r =
          Rect.fromLTRB(side < 0 ? -w * 2.1 : 0, -w, side < 0 ? 0 : w * 2.1, w);
      canvas.drawPath(
        p,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: const [Color(0xFFFFFFFF), Color(0xFFCDBFFF)],
          ).createShader(r),
      );
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.005
          ..color = const Color(0xFF9B8CFF).withAlpha(140),
      );
    }
    final knot =
        Rect.fromCenter(center: Offset.zero, width: w * 0.9, height: w * 1.1);
    canvas.drawOval(
      knot,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFFB9A9FF), Color(0xFF7C6AE6)],
        ).createShader(knot),
    );
    canvas.restore();
  }

  void _face(Canvas canvas, double s) {
    final ink = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.028
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = _ink;

    final eyeY = s * 0.60;
    final lx = s * 0.37;
    final rx = s * 0.63;
    final blinking = t > 0.90 && t < 0.95;

    switch (mood) {
      case MascotMood.sleepy:
        for (final x in [lx, rx]) {
          canvas.drawPath(
            Path()
              ..moveTo(x - s * 0.045, eyeY)
              ..quadraticBezierTo(x, eyeY + s * 0.035, x + s * 0.045, eyeY),
            ink,
          );
        }
        break;
      case MascotMood.sparkle:
        for (final x in [lx, rx]) {
          _star(canvas, Offset(x, eyeY), s * 0.062, _ink);
          canvas.drawCircle(Offset(x - s * 0.012, eyeY - s * 0.014), s * 0.01,
              Paint()..color = Colors.white);
        }
        break;
      default:
        for (final x in [lx, rx]) {
          if (blinking) {
            canvas.drawLine(
                Offset(x - s * 0.04, eyeY), Offset(x + s * 0.04, eyeY), ink);
          } else {
            _glossyEye(canvas, s, Offset(x, eyeY));
          }
          // Little lash flick on the outer corner.
          final out = x < s * 0.5 ? -1.0 : 1.0;
          canvas.drawLine(
            Offset(x + out * s * 0.040, eyeY - s * 0.040),
            Offset(x + out * s * 0.062, eyeY - s * 0.062),
            ink..strokeWidth = s * 0.016,
          );
          ink.strokeWidth = s * 0.028;
        }
    }

    if (mood == MascotMood.worried) {
      canvas.drawLine(Offset(lx - s * 0.05, eyeY - s * 0.085),
          Offset(lx + s * 0.04, eyeY - s * 0.11), ink);
      canvas.drawLine(Offset(rx + s * 0.05, eyeY - s * 0.085),
          Offset(rx - s * 0.04, eyeY - s * 0.11), ink);
    }

    // Blush with soft radial falloff.
    for (final x in [0.26, 0.74]) {
      final r = Rect.fromCenter(
          center: Offset(s * x, s * 0.70), width: s * 0.13, height: s * 0.08);
      canvas.drawOval(
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFFFF6F9C).withAlpha(190),
            const Color(0xFFFF6F9C).withAlpha(0),
          ]).createShader(r),
      );
    }

    // Mouth.
    final mx = s * 0.5;
    final my = s * 0.71;
    switch (mood) {
      case MascotMood.worried:
        canvas.drawPath(
          Path()
            ..moveTo(mx - s * 0.04, my + s * 0.02)
            ..quadraticBezierTo(
                mx, my - s * 0.015, mx + s * 0.04, my + s * 0.02),
          ink,
        );
        break;
      case MascotMood.cozy:
        canvas.drawPath(
          Path()
            ..moveTo(mx - s * 0.035, my)
            ..quadraticBezierTo(mx, my + s * 0.045, mx + s * 0.035, my),
          ink,
        );
        break;
      case MascotMood.sleepy:
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(mx, my + s * 0.01),
                width: s * 0.032,
                height: s * 0.038),
            fill);
        break;
      default:
        canvas.drawPath(
          Path()
            ..moveTo(mx - s * 0.065, my - s * 0.006)
            ..quadraticBezierTo(
                mx, my + s * 0.09, mx + s * 0.065, my - s * 0.006)
            ..close(),
          fill,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(mx, my + s * 0.042),
              width: s * 0.045,
              height: s * 0.024),
          Paint()..color = const Color(0xFFFF7A9C),
        );
    }
  }

  void _glossyEye(Canvas canvas, double s, Offset c) {
    final r = Rect.fromCenter(center: c, width: s * 0.088, height: s * 0.112);
    canvas.drawOval(
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.3),
          colors: [Color(0xFF6A4378), Color(0xFF241228)],
        ).createShader(r),
    );
    canvas.drawCircle(Offset(c.dx - s * 0.014, c.dy - s * 0.026), s * 0.022,
        Paint()..color = Colors.white);
    canvas.drawCircle(Offset(c.dx + s * 0.016, c.dy + s * 0.024), s * 0.009,
        Paint()..color = Colors.white.withAlpha(200));
  }

  void _accessories(Canvas canvas, double s, {required bool behind}) {
    switch (mood) {
      case MascotMood.cozy:
        // Little heart and a hot-water-bottle blush: floating heart.
        _heart(
            canvas,
            Offset(s * 0.80, s * 0.22 - math.sin(t * 6.28) * s * 0.02),
            s * 0.07,
            const Color(0xFFFF5C8A));
        _heart(canvas, Offset(s * 0.2, s * 0.3), s * 0.04,
            const Color(0xFFFFA3BE));
        break;
      case MascotMood.sparkle:
        final tw = 0.6 + 0.4 * math.sin(t * 2 * math.pi * 2);
        _star(canvas, Offset(s * 0.84, s * 0.25), s * 0.06 * tw,
            const Color(0xFFFFC94D));
        _star(canvas, Offset(s * 0.16, s * 0.35), s * 0.045 * (1.2 - tw * 0.4),
            const Color(0xFF6FE0CB));
        _star(canvas, Offset(s * 0.72, s * 0.08), s * 0.03,
            const Color(0xFFFFC94D));
        break;
      case MascotMood.sleepy:
        final drift = (t * 3) % 1.0;
        _zzz(
            canvas,
            Offset(s * 0.78 + drift * s * 0.04, s * 0.26 - drift * s * 0.06),
            s * 0.07,
            1 - drift);
        break;
      case MascotMood.worried:
        // Sweat drop.
        final p = Path()
          ..moveTo(s * 0.80, s * 0.28)
          ..quadraticBezierTo(s * 0.74, s * 0.38, s * 0.80, s * 0.40)
          ..quadraticBezierTo(s * 0.86, s * 0.38, s * 0.80, s * 0.28);
        canvas.drawPath(p, Paint()..color = const Color(0xFF8FD3FF));
        break;
      case MascotMood.happy:
        break;
      case MascotMood.wave:
        break;
    }
  }

  void _star(Canvas canvas, Offset c, double r, Color color) {
    final p = Path();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 - math.pi / 2;
      final rad = i.isEven ? r : r * 0.4;
      final pt = Offset(c.dx + math.cos(a) * rad, c.dy + math.sin(a) * rad);
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    canvas.drawPath(p, Paint()..color = color);
  }

  void _heart(Canvas canvas, Offset c, double r, Color col) {
    final p = Path()
      ..moveTo(c.dx, c.dy + r)
      ..cubicTo(c.dx - r * 2, c.dy - r * 0.2, c.dx - r * 0.7, c.dy - r * 1.4,
          c.dx, c.dy - r * 0.4)
      ..cubicTo(c.dx + r * 0.7, c.dy - r * 1.4, c.dx + r * 2, c.dy - r * 0.2,
          c.dx, c.dy + r);
    canvas.drawPath(p, Paint()..color = col);
  }

  void _zzz(Canvas canvas, Offset c, double size, double opacity) {
    final tp = TextPainter(
      text: TextSpan(
        text: 'z Z',
        style: TextStyle(
          fontSize: size * 1.6,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF7D6BC9).withAlpha((opacity * 255).round()),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c);
  }

  @override
  bool shouldRepaint(_MascotPainter old) =>
      old.t != t || old.jump != jump || old.mood != mood || old.color != color;
}
