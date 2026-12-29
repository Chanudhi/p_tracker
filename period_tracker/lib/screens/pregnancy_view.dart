import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/cycle_store.dart';
import '../utils/date_utils.dart';
import '../theme/app_theme.dart';
import '../theme/ph.dart';
import '../widgets/common.dart';
import '../widgets/fx.dart';
import '../widgets/mascot.dart';

/// Rough, commonly quoted fruit comparisons for the baby's size. They are
/// fun approximations, not measurements.
const _sizes = <(int, String)>[
  (4, 'a poppy seed'),
  (6, 'a lentil'),
  (8, 'a raspberry'),
  (10, 'a strawberry'),
  (12, 'a lime'),
  (14, 'a lemon'),
  (16, 'an avocado'),
  (18, 'a bell pepper'),
  (20, 'a banana'),
  (24, 'an ear of corn'),
  (28, 'an eggplant'),
  (32, 'a squash'),
  (36, 'a papaya'),
  (38, 'a pumpkin'),
];

String _sizeFor(int week) {
  var out = 'tiny, just getting started';
  for (final (w, label) in _sizes) {
    if (week >= w) out = label;
  }
  return out;
}

const _tips = {
  1: 'Rest when you can, eat small meals if you feel queasy, and ask your '
      'doctor or midwife about prenatal vitamins.',
  2: 'Many people feel more energy now. Gentle movement and plenty of water '
      'help. Keep your antenatal check-ups.',
  3: 'Rest, pack your hospital bag and learn the signs of labour. Call your '
      'doctor or midwife if anything worries you.',
};

/// Replaces the Today tab content while pregnancy mode is on.
class PregnancyView extends StatelessWidget {
  const PregnancyView({super.key, required this.store});
  final CycleStore store;

  Future<void> _end(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Turn off pregnancy mode?'),
        content: const Text(
          'Period tracking and predictions will start again. Your logs stay '
          'where they are.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep it on')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Turn off')),
        ],
      ),
    );
    if (ok == true) store.endPregnancy();
  }

  @override
  Widget build(BuildContext context) {
    final week = store.pregnancyWeek;
    final due = store.dueDate!;
    final toGo = daysBetween(today(), due);
    final tri = store.trimester;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        FadeSlideIn(
          index: 1,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.lavender, AppColors.mint],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.lavender.withAlpha(90),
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
                  child: const Mascot(
                      size: 104, mood: MascotMood.sparkle, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(60),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('Trimester $tri',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Week $week',
                        style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                      ),
                      Text(
                        '+ ${store.pregnancyDayOfWeek} '
                        'day${store.pregnancyDayOfWeek == 1 ? '' : 's'}',
                        style: TextStyle(
                            fontSize: 15, color: Colors.white.withAlpha(235)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          index: 2,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(PhosphorIconsFill.calendarBlank,
                        color: AppColors.rose),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Estimated due date',
                          style: TextStyle(color: context.mutedColor)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  DateFormat('EEEE, MMM d, yyyy').format(due),
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: context.inkColor),
                ),
                const SizedBox(height: 4),
                Text(
                  toGo >= 0
                      ? '$toGo day${toGo == 1 ? '' : 's'} to go'
                      : '${-toGo} day${toGo == -1 ? '' : 's'} past the due date',
                  style: TextStyle(color: context.mutedColor),
                ),
                const SizedBox(height: 14),
                _TrimesterBar(progress: store.pregnancyProgress),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final l in ['1st', '2nd', '3rd'])
                      Text(l,
                          style: TextStyle(
                              fontSize: 11, color: context.mutedColor)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SectionTitle('Baby this week'),
        FadeSlideIn(
          index: 3,
          child: AppCard(
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withAlpha(50),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(PhosphorIconsFill.heart,
                      color: AppColors.gold),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'About the size of ${_sizeFor(week)}.',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.inkColor),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SectionTitle('A little tip'),
        FadeSlideIn(
          index: 4,
          child: AppCard(
            child: Text(_tips[tri]!,
                style: TextStyle(height: 1.45, color: context.inkColor)),
          ),
        ),
        if (store.pregnancyOverdue) ...[
          const SizedBox(height: 14),
          AppCard(
            color: AppColors.gold.withAlpha(context.isDark ? 50 : 40),
            child: Text(
              'This is well past the usual due date. If your situation has '
              'changed you can turn pregnancy mode off in Settings.',
              style: TextStyle(height: 1.4, color: context.inkColor),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Text(
          'Dates are estimates from your last period. Your doctor or midwife '
          'can give you a more accurate due date. This is not medical advice.',
          textAlign: TextAlign.center,
          style:
              TextStyle(fontSize: 12, height: 1.4, color: context.mutedColor),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => _end(context),
          child: const Text('Turn off pregnancy mode'),
        ),
      ],
    );
  }
}

class _TrimesterBar extends StatelessWidget {
  const _TrimesterBar({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      return Stack(
        children: [
          Row(
            children: [
              for (final (flex, color) in [
                (13, AppColors.mint),
                (14, AppColors.lavender),
                (13, AppColors.plum),
              ])
                Expanded(
                  flex: flex,
                  child: Container(
                    height: 10,
                    margin: const EdgeInsets.only(right: 3),
                    decoration: BoxDecoration(
                      color: color.withAlpha(70),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
            ],
          ),
          Positioned(
            left: (w * progress - 9).clamp(0.0, w - 18),
            top: -4,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.rose,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(color: AppColors.rose.withAlpha(90), blurRadius: 6),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}
