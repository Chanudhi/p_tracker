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

/// "Dot" - the friendly droplet who lives in the app. Drawn entirely with
/// a [CustomPainter] so it needs no image assets, scales cleanly and can be
/// tinted per cycle phase. It bobs gently and blinks.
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

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Dot the mascot',
      image: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _MascotPainter(
                t: _c.value,
                mood: widget.mood,
                color: widget.color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  _MascotPainter({required this.t, required this.mood, required this.color});

  final double t; // 0..1 looping
  final MascotMood mood;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final bob = math.sin(t * 2 * math.pi) * s * 0.025;
    canvas.save();
    canvas.translate(0, bob);

    // Soft ground shadow (does not bob).
    canvas.save();
    canvas.translate(0, -bob);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.5, s * 0.93),
        width: s * (0.42 - bob / s),
        height: s * 0.055,
      ),
      Paint()..color = Colors.black.withAlpha(30),
    );
    canvas.restore();

    _accessories(canvas, s, behind: true);
    _body(canvas, s);
    _face(canvas, s);
    _accessories(canvas, s, behind: false);

    canvas.restore();
  }

  void _body(Canvas canvas, double s) {
    // Teardrop: pointed top, round belly.
    final path = Path()
      ..moveTo(s * 0.5, s * 0.06)
      ..cubicTo(s * 0.5, s * 0.06, s * 0.14, s * 0.42, s * 0.14, s * 0.62)
      ..cubicTo(s * 0.14, s * 0.82, s * 0.30, s * 0.90, s * 0.5, s * 0.90)
      ..cubicTo(s * 0.70, s * 0.90, s * 0.86, s * 0.82, s * 0.86, s * 0.62)
      ..cubicTo(s * 0.86, s * 0.42, s * 0.5, s * 0.06, s * 0.5, s * 0.06)
      ..close();

    final light = Color.lerp(color, Colors.white, 0.35)!;
    final deep = Color.lerp(color, Colors.black, 0.12)!;
    final rect = Rect.fromLTWH(0, 0, s, s);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, color, deep],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );

    // Glossy highlight.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.34, s * 0.52),
        width: s * 0.11,
        height: s * 0.2,
      ),
      Paint()..color = Colors.white.withAlpha(110),
    );
    canvas.drawCircle(
      Offset(s * 0.35, s * 0.35),
      s * 0.022,
      Paint()..color = Colors.white.withAlpha(140),
    );
  }

  void _face(Canvas canvas, double s) {
    final ink = Paint()
      ..color = const Color(0xFF3B2340)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.028
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = const Color(0xFF3B2340);

    final eyeY = s * 0.60;
    final lx = s * 0.37;
    final rx = s * 0.63;

    // Blink for a short moment each loop.
    final blinking = t > 0.90 && t < 0.95;

    switch (mood) {
      case MascotMood.sleepy:
        // Closed, relaxed eyes.
        for (final x in [lx, rx]) {
          final p = Path()
            ..moveTo(x - s * 0.04, eyeY)
            ..quadraticBezierTo(x, eyeY + s * 0.03, x + s * 0.04, eyeY);
          canvas.drawPath(p, ink);
        }
        break;
      case MascotMood.sparkle:
        // Star eyes.
        for (final x in [lx, rx]) {
          _star(canvas, Offset(x, eyeY), s * 0.055, const Color(0xFF3B2340));
        }
        break;
      default:
        if (blinking) {
          for (final x in [lx, rx]) {
            canvas.drawLine(
                Offset(x - s * 0.035, eyeY), Offset(x + s * 0.035, eyeY), ink);
          }
        } else {
          for (final x in [lx, rx]) {
            canvas.drawOval(
              Rect.fromCenter(
                  center: Offset(x, eyeY), width: s * 0.065, height: s * 0.085),
              fill,
            );
            canvas.drawCircle(Offset(x + s * 0.012, eyeY - s * 0.02), s * 0.012,
                Paint()..color = Colors.white);
          }
        }
    }

    if (mood == MascotMood.worried) {
      // Slanted brows.
      canvas.drawLine(Offset(lx - s * 0.05, eyeY - s * 0.075),
          Offset(lx + s * 0.04, eyeY - s * 0.10), ink);
      canvas.drawLine(Offset(rx + s * 0.05, eyeY - s * 0.075),
          Offset(rx - s * 0.04, eyeY - s * 0.10), ink);
    }

    // Blush.
    final blush = Paint()..color = const Color(0xFFFF8FB0).withAlpha(120);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(s * 0.27, s * 0.69),
            width: s * 0.10,
            height: s * 0.06),
        blush);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(s * 0.73, s * 0.69),
            width: s * 0.10,
            height: s * 0.06),
        blush);

    // Mouth.
    final mx = s * 0.5;
    final my = s * 0.70;
    final mouth = Path();
    switch (mood) {
      case MascotMood.worried:
        mouth
          ..moveTo(mx - s * 0.04, my + s * 0.02)
          ..quadraticBezierTo(mx, my - s * 0.015, mx + s * 0.04, my + s * 0.02);
        canvas.drawPath(mouth, ink);
        break;
      case MascotMood.cozy:
        mouth
          ..moveTo(mx - s * 0.035, my)
          ..quadraticBezierTo(mx, my + s * 0.04, mx + s * 0.035, my);
        canvas.drawPath(mouth, ink);
        break;
      case MascotMood.sleepy:
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(mx, my + s * 0.01),
                width: s * 0.03,
                height: s * 0.035),
            fill);
        break;
      default:
        // Open smile.
        mouth
          ..moveTo(mx - s * 0.06, my - s * 0.005)
          ..quadraticBezierTo(mx, my + s * 0.08, mx + s * 0.06, my - s * 0.005)
          ..close();
        canvas.drawPath(mouth, fill);
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(mx, my + s * 0.038),
                width: s * 0.04,
                height: s * 0.022),
            Paint()..color = const Color(0xFFFF7A9C));
    }
  }

  void _accessories(Canvas canvas, double s, {required bool behind}) {
    if (behind) {
      if (mood == MascotMood.wave) {
        // Waving arm on the right (behind body edge).
        final swing = math.sin(t * 2 * math.pi * 2) * 0.35;
        canvas.save();
        canvas.translate(s * 0.84, s * 0.62);
        canvas.rotate(-0.6 + swing);
        final arm = RRect.fromRectAndRadius(
          Rect.fromLTWH(0, -s * 0.03, s * 0.17, s * 0.06),
          Radius.circular(s * 0.03),
        );
        canvas.drawRRect(
            arm, Paint()..color = Color.lerp(color, Colors.black, 0.08)!);
        canvas.restore();
      }
      return;
    }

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
        _flower(canvas, Offset(s * 0.5, s * 0.035), s * 0.06);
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

  void _flower(Canvas canvas, Offset c, double r) {
    final petal = Paint()..color = const Color(0xFFFFE08A);
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5;
      canvas.drawCircle(Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r),
          r * 0.7, petal);
    }
    canvas.drawCircle(c, r * 0.6, Paint()..color = const Color(0xFFFF9F43));
  }

  void _zzz(Canvas canvas, Offset c, double size, double opacity) {
    final tp = TextPainter(
      text: TextSpan(
        text: 'z Z',
        style: TextStyle(
          fontSize: size * 1.6,
          fontWeight: FontWeight.w900,
          color: const Color(0xFF7D6BC9).withAlpha((opacity * 255).round()),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c);
  }

  @override
  bool shouldRepaint(_MascotPainter old) =>
      old.t != t || old.mood != mood || old.color != color;
}
