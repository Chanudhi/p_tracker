import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'mascot.dart';

/// Soft pastel background with big blurred colour blobs that drift slowly.
/// Put it behind a screen's content to give every page a colourful glow.
class SoftBackdrop extends StatefulWidget {
  const SoftBackdrop({super.key, this.child, this.animate = true});
  final Widget? child;
  final bool animate;

  @override
  State<SoftBackdrop> createState() => _SoftBackdropState();
}

class _SoftBackdropState extends State<SoftBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _BlobPainter(_c.value, dark),
            ),
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _BlobPainter extends CustomPainter {
  _BlobPainter(this.t, this.dark);
  final double t;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF241A2E), AppColors.nightBg]
              : const [Color(0xFFFFEEF3), AppColors.cream],
        ).createShader(Offset.zero & size),
    );

    final a = t * 2 * math.pi;
    final alpha = dark ? 70 : 85;
    void blob(Color c, double fx, double fy, double r, double phase) {
      final dx = math.sin(a + phase) * size.width * 0.05;
      final dy = math.cos(a + phase) * size.height * 0.03;
      canvas.drawCircle(
        Offset(size.width * fx + dx, size.height * fy + dy),
        r,
        Paint()
          ..color = c.withAlpha(alpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.55),
      );
    }

    final w = size.width;
    blob(AppColors.rose, 0.05, 0.04, w * 0.42, 0);
    blob(AppColors.lavender, 0.98, 0.16, w * 0.38, 2);
    blob(AppColors.mint, 0.0, 0.62, w * 0.34, 4);
    blob(AppColors.gold, 1.0, 0.92, w * 0.38, 1);
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.t != t || old.dark != dark;
}

/// Three colourful drops bouncing in sequence. Use anywhere you would show a
/// spinner.
class DropLoader extends StatefulWidget {
  const DropLoader({super.key, this.size = 14, this.colors});
  final double size;
  final List<Color>? colors;

  @override
  State<DropLoader> createState() => _DropLoaderState();
}

class _DropLoaderState extends State<DropLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors ??
        const [AppColors.rose, AppColors.lavender, AppColors.mint];
    final s = widget.size;
    return Semantics(
      label: 'Loading',
      child: SizedBox(
        height: s * 2.6,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: s * 0.3),
                  child: _drop(i, colors[i % colors.length], s),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drop(int i, Color color, double s) {
    final p = ((_c.value - i * 0.15) % 1.0);
    final up = p < 0.5 ? math.sin(p / 0.5 * math.pi) : 0.0;
    return Transform.translate(
      offset: Offset(0, -up * s * 1.4),
      child: Transform.scale(
        scaleY: 1 + (p > 0.5 && p < 0.65 ? -0.2 : 0) + up * 0.15,
        alignment: Alignment.bottomCenter,
        child: Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.4),
              colors: [Color.lerp(color, Colors.white, 0.5)!, color],
            ),
            boxShadow: [
              BoxShadow(
                color: color.withAlpha(90),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen splash shown while the app wakes up.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SoftBackdrop(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Mascot(size: 190, mood: MascotMood.wave),
              const SizedBox(height: 8),
              ShaderMask(
                shaderCallback: (r) => const LinearGradient(
                  colors: [AppColors.rose, AppColors.plum],
                ).createShader(r),
                child: const Text(
                  'Dot',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Text(
                'your cycle buddy',
                style: TextStyle(color: context.mutedColor, fontSize: 14),
              ),
              const SizedBox(height: 28),
              const DropLoader(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fades and slides its child up into place. Give each item in a list a
/// growing [index] for a staggered entrance. Uses one controller with an
/// [Interval] (no timers) so it is safe in tests.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final int _delayMs = math.min(widget.index, 8) * 70;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 450 + _delayMs),
  )..forward();

  late final Animation<double> _curve = CurvedAnimation(
    parent: _c,
    curve: Interval(_delayMs / (450 + _delayMs), 1, curve: Curves.easeOutCubic),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.12), end: Offset.zero)
            .animate(_curve),
        child: widget.child,
      ),
    );
  }
}
