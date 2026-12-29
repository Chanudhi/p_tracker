import 'package:flutter/material.dart';
import '../widgets/emoji.dart';
import '../theme/ph.dart';
import 'package:intl/intl.dart';

import '../models/day_log.dart';
import '../services/cycle_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/mascot.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key, required this.store});
  final CycleStore store;

  @override
  Widget build(BuildContext context) {
    if (!store.hasData) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Mascot(size: 150, mood: MascotMood.wave),
              const SizedBox(height: 16),
              Text(
                'No insights yet',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: context.inkColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Log a few periods and Dot will show your averages, patterns and trends here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.mutedColor),
              ),
            ],
          ),
        ),
      );
    }

    final avgCycle = store.averageCycle;
    final avgPeriod = store.averagePeriod;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        for (final f in store.healthFlags)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              color: AppColors.gold.withAlpha(context.isDark ? 50 : 40),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(PhosphorIconsFill.heartbeat,
                      color: AppColors.gold),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.title,
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: context.inkColor)),
                        const SizedBox(height: 4),
                        Text(f.detail,
                            style: TextStyle(
                                height: 1.4, color: context.mutedColor)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatTile(
                icon: PhosphorIconsRegular.arrowsClockwise,
                color: AppColors.lavender,
                value: avgCycle == null
                    ? '${store.cycleLength} days'
                    : '${avgCycle.toStringAsFixed(1)} days',
                label:
                    avgCycle == null ? 'Cycle (your setting)' : 'Average cycle',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(
                icon: PhosphorIconsFill.drop,
                color: AppColors.rose,
                value: avgPeriod == null
                    ? '-'
                    : '${avgPeriod.toStringAsFixed(1)} days',
                label: 'Average period',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatTile(
                icon: PhosphorIconsRegular.sparkle,
                color: AppColors.mint,
                value: store.regularity ?? 'Need 3+ cycles',
                label: 'Regularity',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(
                icon: PhosphorIconsRegular.notePencil,
                color: AppColors.plum,
                value: '${store.loggedDays}',
                label: 'Days logged',
              ),
            ),
          ],
        ),
        const SectionTitle('Cycle length'),
        _CycleBars(store: store),
        const SectionTitle('Period history'),
        _History(store: store),
        const SectionTitle('Top symptoms'),
        _Symptoms(store: store),
        const SectionTitle('Moods'),
        _Moods(store: store),
      ],
    );
  }
}

class _CycleBars extends StatelessWidget {
  const _CycleBars({required this.store});
  final CycleStore store;

  @override
  Widget build(BuildContext context) {
    final all = store.cycleLengths;
    if (all.isEmpty) {
      return AppCard(
        child: Text(
          'Log your next period to see how long your cycles are.',
          style: TextStyle(color: context.mutedColor),
        ),
      );
    }
    final data = all.length > 8 ? all.sublist(all.length - 8) : all;
    final maxV = data.reduce((a, b) => a > b ? a : b);
    const chartHeight = 130.0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: chartHeight + 36,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final v in data)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '$v',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: context.inkColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: chartHeight * (v / maxV),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: (v >= 21 && v <= 35)
                                    ? [AppColors.lavender, AppColors.rose]
                                    : [AppColors.gold, AppColors.rose],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Days between period starts, most recent on the right. '
            'Cycles of 21–35 days are considered typical.',
            style: TextStyle(fontSize: 12, color: context.mutedColor),
          ),
        ],
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({required this.store});
  final CycleStore store;

  @override
  Widget build(BuildContext context) {
    final runs = store.runs.reversed.take(6).toList();
    final fmt = DateFormat('MMM d');
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Column(
        children: [
          for (final r in runs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.rose.withAlpha(35),
                  shape: BoxShape.circle,
                ),
                child: const Icon(PhosphorIconsFill.drop,
                    color: AppColors.rose, size: 20),
              ),
              title: Text(
                r.length == 1
                    ? fmt.format(r.start)
                    : '${fmt.format(r.start)} – ${fmt.format(r.end)}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: context.inkColor,
                ),
              ),
              trailing: Text(
                '${r.length} ${r.length == 1 ? 'day' : 'days'}',
                style: TextStyle(color: context.mutedColor),
              ),
            ),
        ],
      ),
    );
  }
}

class _Symptoms extends StatelessWidget {
  const _Symptoms({required this.store});
  final CycleStore store;

  @override
  Widget build(BuildContext context) {
    final counts = store.symptomCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (counts.isEmpty) {
      return AppCard(
        child: Text(
          'Symptoms you log will show up here.',
          style: TextStyle(color: context.mutedColor),
        ),
      );
    }
    final top = counts.take(5).toList();
    final maxV = top.first.value;
    return AppCard(
      child: Column(
        children: [
          for (final e in top)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: EmojiLabel(
                      symptomById(e.key)?.emoji ?? '',
                      symptomById(e.key)?.label ?? e.key,
                      size: 18,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context.inkColor),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: e.value / maxV,
                        minHeight: 12,
                        color: AppColors.plum,
                        backgroundColor: AppColors.plum.withAlpha(35),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('${e.value}×',
                      style: TextStyle(color: context.mutedColor)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Moods extends StatelessWidget {
  const _Moods({required this.store});
  final CycleStore store;

  @override
  Widget build(BuildContext context) {
    final counts = store.moodCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (counts.isEmpty) {
      return AppCard(
        child: Text(
          'Moods you log will show up here.',
          style: TextStyle(color: context.mutedColor),
        ),
      );
    }
    return AppCard(
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final e in counts)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.lavender.withAlpha(40),
                borderRadius: BorderRadius.circular(16),
              ),
              child: EmojiLabel(
                moodById(e.key)?.emoji ?? '🙂',
                '${e.value}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.inkColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
