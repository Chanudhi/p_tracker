import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/app_lock.dart';
import '../theme/app_theme.dart';
import '../theme/ph.dart';
import '../widgets/fx.dart';
import '../widgets/mascot.dart';

/// Shown while the app is locked: Dot guards the diary behind a PIN pad.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.lock});
  final AppLock lock;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  bool _wrong = false;
  Timer? _tick;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  @override
  void initState() {
    super.initState();
    // Offer the fingerprint straight away when it is enabled.
    if (widget.lock.useBiometrics) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _bio() => widget.lock.unlockWithBiometrics();

  void _press(String d) {
    if (widget.lock.blockedSeconds(DateTime.now()) > 0) return;
    HapticFeedback.selectionClick();
    if (_pin.length >= 6) return;
    setState(() {
      _pin += d;
      _wrong = false;
    });
  }

  void _submit() {
    if (_pin.length < 4) return;
    final ok = widget.lock.unlockWithPin(_pin);
    if (!ok) {
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
      setState(() {
        _pin = '';
        _wrong = true;
      });
      _startBlockTimer();
    }
  }

  void _startBlockTimer() {
    _tick?.cancel();
    if (widget.lock.blockedSeconds(DateTime.now()) > 0) {
      _tick = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        setState(() {});
        if (widget.lock.blockedSeconds(DateTime.now()) == 0) t.cancel();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocked = widget.lock.blockedSeconds(DateTime.now());
    final status = blocked > 0
        ? 'Too many tries. Wait $blocked s'
        : _wrong
            ? 'Wrong PIN, try again'
            : 'Enter your PIN';

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SoftBackdrop(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Column(
                    children: [
                      const Mascot(size: 130, mood: MascotMood.cozy),
                      const SizedBox(height: 4),
                      Text('Dot is guarding your diary',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: context.inkColor)),
                      const SizedBox(height: 6),
                      Text(status,
                          style: TextStyle(
                              color: (_wrong || blocked > 0)
                                  ? AppColors.roseDeep
                                  : context.mutedColor)),
                      const SizedBox(height: 18),
                      AnimatedBuilder(
                        animation: _shake,
                        builder: (context, child) => Transform.translate(
                          offset: Offset(
                              (1 - _shake.value) *
                                  (_shake.isAnimating ? 12 : 0) *
                                  ((_shake.value * 12).floor().isEven ? 1 : -1),
                              0),
                          child: child,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < 6; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                margin: const EdgeInsets.all(6),
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i < _pin.length
                                      ? AppColors.rose
                                      : AppColors.rose.withAlpha(40),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      _pad(context),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _key(Widget child, VoidCallback? onTap, {String? label}) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Semantics(
        button: true,
        label: label,
        child: Material(
          color: context.cardColor,
          shape: const CircleBorder(),
          elevation: 1.5,
          shadowColor: AppColors.rose.withAlpha(60),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 68, height: 68, child: Center(child: child)),
          ),
        ),
      ),
    );
  }

  Widget _pad(BuildContext context) {
    Widget digit(String d) => _key(
          Text(d,
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: context.inkColor)),
          () => _press(d),
          label: d,
        );
    Widget row(List<String> ds) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [for (final d in ds) digit(d)]);

    return Column(
      children: [
        row(['1', '2', '3']),
        row(['4', '5', '6']),
        row(['7', '8', '9']),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            widget.lock.useBiometrics
                ? _key(
                    const Icon(PhosphorIconsRegular.fingerprint,
                        color: AppColors.rose),
                    _bio,
                    label: 'Use fingerprint')
                : const SizedBox(width: 80, height: 80),
            digit('0'),
            _key(
              _pin.length >= 4
                  ? const Icon(PhosphorIconsBold.check, color: AppColors.mint)
                  : const Icon(PhosphorIconsBold.backspace,
                      color: AppColors.rose),
              _pin.length >= 4
                  ? _submit
                  : (_pin.isEmpty
                      ? null
                      : () => setState(
                          () => _pin = _pin.substring(0, _pin.length - 1))),
              label: _pin.length >= 4 ? 'Unlock' : 'Delete',
            ),
          ],
        ),
        if (_pin.length >= 4)
          TextButton(
            onPressed: () =>
                setState(() => _pin = _pin.substring(0, _pin.length - 1)),
            child: const Text('Delete last digit'),
          ),
      ],
    );
  }
}
