import 'dart:math' as math;
import '../widgets/popups.dart';
import '../widgets/emoji.dart';

import 'package:flutter/material.dart';
import '../theme/ph.dart';
import 'package:intl/intl.dart';

import '../models/day_log.dart';
import '../services/cycle_store.dart';
import '../services/predictor.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/common.dart';
import 'pregnancy_view.dart';
import '../widgets/log_sheet.dart';
import '../widgets/fx.dart';
import '../widgets/mascot.dart';

class PhaseCopy {
  const PhaseCopy(this.title, this.message);
  final String title;
  final String message;
}

PhaseCopy phaseCopy(Phase p, int daysLate) {
  switch (p) {
    case Phase.period:
      return const PhaseCopy('Period',
          'Be gentle with yourself. Warmth, water and rest can really help.');
    case Phase.follicular:
      return const PhaseCopy('Follicular phase',
          'Energy is rising. A great time to start something new.');
    case Phase.fertile:
      return const PhaseCopy('Fertile window',
          'Chances of conception are higher over the next few days.');
    case Phase.ovulation:
      return const PhaseCopy(
          'Ovulation day', 'Your fertility is at its peak today.');
    case Phase.luteal:
      return const PhaseCopy('Luteal phase',
          'You may feel more tired or sensitive. Go easy and snack well.');
    case Phase.late:
      return PhaseCopy('Period is late',
          '$daysLate ${daysLate == 1 ? 'day' : 'days'} later than predicted. Cycles vary, so log it when it starts.');
    case Phase.none:
      return const PhaseCopy("Let's get started",
          'Log the first day of your last period to see predictions.');
  }
}

class OverviewScreen extends StatelessWidget {
  const OverviewScreen({super.key, required this.store, this.name});
  final CycleStore store;
  final String? name;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    if (store.pregnant) return PregnancyView(store: store);
    final phase = store.phase;
    final color = AppColors.forPhase(phase);
    final copy = phaseCopy(phase, store.daysLate);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
          child: EmojiLabel(
            '💗',
            name == null || name!.isEmpty
                ? _greeting()
                : '${_greeting()}, $name',
            style: TextStyle(color: context.mutedColor, fontSize: 16),
          ),
        ),
        FadeSlideIn(
          index: 1,
          child:
              _HeroCard(store: store, phase: phase, color: color, copy: copy),
        ),
        if (store.hasData) ...[
          const SizedBox(height: 16),
          FadeSlideIn(index: 2, child: _CountdownCard(store: store)),
          const SizedBox(height: 16),
          FadeSlideIn(index: 3, child: _PhaseTimeline(store: store)),
          const SectionTitle('Coming up'),
          FadeSlideIn(index: 4, child: _ComingUp(store: store)),
        ],
        const SectionTitle('Quick actions'),
        FadeSlideIn(index: 5, child: _Actions(store: store)),
        const SectionTitle('Today'),
        FadeSlideIn(index: 6, child: _TodayLog(store: store)),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.store,
    required this.phase,
    required this.color,
    required this.copy,
  });

  final CycleStore store;
  final Phase phase;
  final Color color;
  final PhaseCopy copy;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, Color.lerp(color, Colors.black, 0.22)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(90),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(60),
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(6),
            child: Mascot(
              size: 104,
              mood: mascotMoodFor(phase),
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (store.cycleDay > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(60),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Day ${store.cycleDay}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  copy.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  copy.message,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: Colors.white.withAlpha(235),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _rangeText(DateTimeRange r) {
  if (sameDay(r.start, r.end)) return DateFormat('MMM d').format(r.start);
  final sameMonth = r.start.month == r.end.month;
  return '${DateFormat('MMM d').format(r.start)} to '
      '${sameMonth ? r.end.day : DateFormat('MMM d').format(r.end)}';
}

class _ConfidenceChip extends StatelessWidget {
  const _ConfidenceChip(this.p);
  final CyclePrediction p;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (p.confidence) {
      Confidence.high => ('High confidence', AppColors.mint),
      Confidence.medium => ('Medium confidence', AppColors.gold),
      Confidence.low => ('Low confidence, cycles vary', AppColors.sky),
      Confidence.learning => ('Still learning you', AppColors.lavender),
    };
    return Tooltip(
      message: 'Based on ${p.used} logged cycle${p.used == 1 ? '' : 's'}'
          '${p.ignored > 0 ? ', ${p.ignored} unusual one ignored' : ''}. '
          'About 80% of the time your next cycle lands in this range.',
      triggerMode: TooltipTriggerMode.tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withAlpha(40),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color.lerp(color, Colors.black, 0.35),
          ),
        ),
      ),
    );
  }
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({required this.store});
  final CycleStore store;

  @override
  Widget build(BuildContext context) {
    final until = store.daysUntilNext ?? 0;
    final next = store.nextPeriodStart!;
    final late = until < 0;
    final big = late ? '${-until}' : '$until';
    final unit = late
        ? (until == -1 ? 'day late' : 'days late')
        : (until == 1 ? 'day left' : 'days left');

    return AppCard(
      child: Row(
        children: [
          SizedBox(
            width: 112,
            height: 112,
            child: CustomPaint(
              painter: _RingPainter(
                progress: store.cycleProgress,
                color: late ? AppColors.sky : AppColors.rose,
                track: AppColors.rose.withAlpha(35),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      big,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: context.inkColor,
                      ),
                    ),
                    Text(
                      unit,
                      style: TextStyle(fontSize: 12, color: context.mutedColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  late ? 'Expected on' : 'Next period',
                  style: TextStyle(color: context.mutedColor),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('EEE, MMM d').format(next),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: context.inkColor,
                  ),
                ),
                const SizedBox(height: 8),
                if (store.nextPeriodRange != null) ...[
                  Text(
                    'Likely ${_rangeText(store.nextPeriodRange!)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.rose,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _ConfidenceChip(store.prediction),
                ] else
                  Text(
                    'Cycle length: ${store.effectiveCycleLength} days',
                    style: TextStyle(fontSize: 12, color: context.mutedColor),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, base..color = track);
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      base..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

class _PhaseTimeline extends StatelessWidget {
  const _PhaseTimeline({required this.store});
  final CycleStore store;

  @override
  Widget build(BuildContext context) {
    final cycle = store.effectiveCycleLength;
    final period = store.effectivePeriodLength.clamp(1, cycle - 8);
    final ov = cycle - 14;
    final fertileStart = (ov - 5).clamp(period + 1, cycle);
    final fertileEnd = (ov + 1).clamp(fertileStart, cycle);
    final follicular = math.max(1, fertileStart - 1 - period);
    final fertile = fertileEnd - fertileStart + 1;
    final luteal = math.max(1, cycle - period - follicular - fertile);

    Widget seg(int flex, Color c, {bool first = false, bool last = false}) {
      return Expanded(
        flex: flex,
        child: Container(
          height: 14,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.horizontal(
              left: Radius.circular(first ? 8 : 3),
              right: Radius.circular(last ? 8 : 3),
            ),
          ),
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your cycle',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.inkColor,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              final frac = (store.cycleDay / cycle).clamp(0.0, 1.0);
              final x = (c.maxWidth * frac).clamp(8.0, c.maxWidth - 8);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Row(
                    children: [
                      seg(period, AppColors.rose, first: true),
                      seg(follicular, AppColors.lavender),
                      seg(fertile, AppColors.mint),
                      seg(luteal, AppColors.plum, last: true),
                    ],
                  ),
                  Positioned(
                    left: x - 9,
                    top: -2,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: context.inkColor, width: 3),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          const Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              LegendDot(color: AppColors.rose, label: 'Period'),
              LegendDot(color: AppColors.lavender, label: 'Follicular'),
              LegendDot(color: AppColors.mint, label: 'Fertile'),
              LegendDot(color: AppColors.plum, label: 'Luteal'),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComingUp extends StatelessWidget {
  const _ComingUp({required this.store});
  final CycleStore store;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('MMM d');
    final win = store.nextFertileWindow!;
    final ov = store.nextOvulation!;
    final t = today();

    // Once the fertile window has passed, point at the period instead.
    final windowPassed = win.end.isBefore(t);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: StatTile(
            icon: PhosphorIconsRegular.flower,
            color: AppColors.mint,
            value: windowPassed
                ? 'Passed'
                : '${fmt.format(win.start)} – ${fmt.format(win.end)}',
            label: 'Fertile window',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile(
            icon: PhosphorIconsRegular.sunDim,
            color: AppColors.gold,
            value: ov.isBefore(t) ? 'Passed' : fmt.format(ov),
            label: 'Ovulation',
          ),
        ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.store});
  final CycleStore store;

  Future<void> _pickDate(BuildContext context) async {
    final t = today();
    final picked = await showDotDatePicker(
      context,
      initial: t,
      first: addDays(t, -365),
      last: t,
      title: 'When did your period start?',
    );
    if (picked == null || !context.mounted) return;
    runWithUndo(
      context,
      store,
      'Period recorded from ${DateFormat('MMM d').format(picked)}',
      () => store.startPeriod(picked),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = today();
    final loggedToday = store.isPeriodDay(t);
    final ongoing = store.phase == Phase.period && !loggedToday;

    final String label;
    final VoidCallback onPressed;
    if (loggedToday) {
      label = 'Today is logged as a period day';
      onPressed = () => runWithUndo(
            context,
            store,
            'Removed today from your period',
            () => store.removePeriodDay(t),
          );
    } else if (ongoing) {
      label = 'Still bleeding today';
      onPressed = () => runWithUndo(
            context,
            store,
            'Added today to your period',
            () => store.togglePeriodDay(t),
          );
    } else {
      label = 'My period started today';
      onPressed = () => runWithUndo(
            context,
            store,
            'Period recorded for today',
            () => store.startPeriod(t),
          );
    }

    return AppCard(
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: loggedToday
                ? OutlinedButton.icon(
                    onPressed: onPressed,
                    icon: const Icon(PhosphorIconsFill.checkCircle,
                        color: AppColors.rose),
                    label: Text(label),
                  )
                : FilledButton.icon(
                    onPressed: onPressed,
                    icon: const Icon(PhosphorIconsFill.drop),
                    label: Text(label),
                  ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickDate(context),
                  icon: const Icon(PhosphorIconsRegular.calendarPlus, size: 20),
                  label: const Text('Other date'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showLogSheet(context, store, t),
                  icon: const Icon(PhosphorIconsFill.heart, size: 20),
                  label: const Text('How I feel'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayLog extends StatelessWidget {
  const _TodayLog({required this.store});
  final CycleStore store;

  @override
  Widget build(BuildContext context) {
    final log = store.logFor(today());
    if (log == null) {
      return AppCard(
        child: Row(
          children: [
            const Text('📝', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Nothing logged yet. Tap “How I feel” to add your mood and symptoms.',
                style: TextStyle(color: context.mutedColor),
              ),
            ),
          ],
        ),
      );
    }
    final mood = moodById(log.mood);
    return AppCard(
      onTap: () => showLogSheet(context, store, today()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mood != null)
            EmojiLabel(
              mood.emoji,
              mood.label,
              size: 24,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.inkColor,
              ),
            ),
          if (log.symptoms.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in log.symptoms)
                  Chip(
                    label: EmojiLabel(symptomById(id)?.emoji ?? '',
                        symptomById(id)?.label ?? id, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
          if (log.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(log.note, style: TextStyle(color: context.mutedColor)),
          ],
        ],
      ),
    );
  }
}
