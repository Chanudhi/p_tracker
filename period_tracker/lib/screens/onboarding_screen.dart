import 'package:flutter/material.dart';
import '../widgets/popups.dart';
import '../theme/ph.dart';
import 'package:intl/intl.dart';

import '../services/cycle_store.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/mascot.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.store});
  final CycleStore store;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  DateTime? _lastPeriod;
  double _cycle = 28;
  double _period = 5;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < 2) {
      _pages.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.store.completeOnboarding(
        lastPeriodStart: _lastPeriod,
        cycle: _cycle.round(),
        period: _period.round(),
      );
    }
  }

  Future<void> _pickDate() async {
    final t = today();
    final picked = await showDotDatePicker(
      context,
      initial: _lastPeriod ?? t,
      first: addDays(t, -365),
      last: t,
      title: 'First day of your last period',
    );
    if (picked != null) setState(() => _lastPeriod = dateOnly(picked));
  }

  Widget _page1() => const _Page(
        mascot: Mascot(size: 200, mood: MascotMood.wave),
        title: "Hi, I'm Dot!",
        body: "I'll help you understand your cycle, predict your next period "
            "and keep track of how you feel. Let's set things up. It takes "
            "less than a minute.",
      );

  Widget _page2() => _Page(
        mascot: const Mascot(size: 120, mood: MascotMood.happy),
        title: 'About your cycle',
        body: 'You can change all of this later.',
        child: Column(
          children: [
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(PhosphorIconsFill.calendarBlank),
              label: Text(
                _lastPeriod == null
                    ? 'When did your last period start?'
                    : DateFormat('EEE, MMM d, yyyy').format(_lastPeriod!),
              ),
            ),
            const SizedBox(height: 18),
            _Labeled(
              label: 'Cycle length',
              value: '${_cycle.round()} days',
              child: Slider(
                min: 20,
                max: 45,
                divisions: 25,
                value: _cycle,
                onChanged: (v) => setState(() => _cycle = v),
              ),
            ),
            _Labeled(
              label: 'Period length',
              value: '${_period.round()} days',
              child: Slider(
                min: 2,
                max: 10,
                divisions: 8,
                value: _period,
                onChanged: (v) => setState(() => _period = v),
              ),
            ),
          ],
        ),
      );

  Widget _page3() => const _Page(
        mascot: Mascot(size: 180, mood: MascotMood.sparkle),
        title: 'Private by design',
        body: 'Your data never leaves this phone. Predictions are estimates, '
            'not medical advice, and are not a form of contraception.',
      );

  @override
  Widget build(BuildContext context) {
    final last = _page == 2;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [_page1(), _page2(), _page3()],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.all(4),
                    width: i == _page ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? AppColors.rose
                          : AppColors.rose.withAlpha(60),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _next,
                  child: Text(last
                      ? (_lastPeriod == null
                          ? 'Start without a date'
                          : "Let's go!")
                      : 'Next'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({
    required this.mascot,
    required this.title,
    required this.body,
    this.child,
  });

  final Widget mascot;
  final String title;
  final String body;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 12),
          mascot,
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: context.inkColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 16, height: 1.45, color: context.mutedColor),
          ),
          if (child != null) ...[
            const SizedBox(height: 24),
            child!,
          ],
        ],
      ),
    );
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled({
    required this.label,
    required this.value,
    required this.child,
  });
  final String label;
  final String value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: context.inkColor)),
            ),
            Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.rose)),
          ],
        ),
        child,
      ],
    );
  }
}
