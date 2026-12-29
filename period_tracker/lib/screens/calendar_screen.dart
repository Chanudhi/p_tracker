import 'package:flutter/material.dart';
import '../widgets/emoji.dart';
import '../theme/ph.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/day_log.dart';
import '../services/cycle_store.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/common.dart';
import '../widgets/log_sheet.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.store});
  final CycleStore store;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focused = today();
  DateTime _selected = today();

  Widget _cell(BuildContext context, DateTime day, {bool isToday = false}) {
    final store = widget.store;
    final d = dateOnly(day);
    final kind = store.kindOf(d);
    final selected = sameDay(d, _selected);
    final hasLog = store.logFor(d) != null;

    Color? fill;
    Color? border;
    var text = context.inkColor;
    var weight = FontWeight.w500;

    switch (kind) {
      case DayKind.period:
        fill = AppColors.rose;
        text = Colors.white;
        weight = FontWeight.w800;
        break;
      case DayKind.predictedPeriod:
        fill = AppColors.rose.withAlpha(30);
        border = AppColors.rose;
        text = AppColors.rose;
        break;
      case DayKind.ovulation:
        fill = AppColors.gold;
        text = const Color(0xFF3B2340);
        weight = FontWeight.w800;
        break;
      case DayKind.fertile:
        fill = AppColors.mint.withAlpha(70);
        break;
      case DayKind.none:
        break;
    }
    if (isToday && border == null && fill == null) {
      border = context.mutedColor;
    }

    return Container(
      margin: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: selected
            ? Border.all(color: Theme.of(context).colorScheme.primary, width: 3)
            : (border != null ? Border.all(color: border, width: 1.5) : null),
      ),
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            '${d.day}',
            style: TextStyle(
              color: text,
              fontWeight: isToday ? FontWeight.w900 : weight,
            ),
          ),
          if (hasLog)
            Positioned(
              bottom: 4,
              child: Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: kind == DayKind.period ? Colors.white : AppColors.plum,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final now = today();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: TableCalendar<void>(
            firstDay: DateTime.utc(2015, 1, 1),
            lastDay: DateTime.utc(now.year + 3, 12, 31),
            focusedDay: _focused,
            calendarFormat: CalendarFormat.month,
            availableCalendarFormats: const {CalendarFormat.month: 'Month'},
            startingDayOfWeek: StartingDayOfWeek.monday,
            rowHeight: 48,
            selectedDayPredicate: (d) => sameDay(d, _selected),
            onDaySelected: (selected, focused) => setState(() {
              _selected = dateOnly(selected);
              _focused = focused;
            }),
            onPageChanged: (focused) => _focused = focused,
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.inkColor,
              ),
              leftChevronIcon:
                  Icon(PhosphorIconsBold.caretLeft, color: context.inkColor),
              rightChevronIcon:
                  Icon(PhosphorIconsBold.caretRight, color: context.inkColor),
            ),
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: TextStyle(color: context.mutedColor, fontSize: 12),
              weekendStyle: TextStyle(color: context.mutedColor, fontSize: 12),
            ),
            calendarStyle: const CalendarStyle(outsideDaysVisible: false),
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (c, day, _) => _cell(c, day),
              todayBuilder: (c, day, _) => _cell(c, day, isToday: true),
              selectedBuilder: (c, day, _) =>
                  _cell(c, day, isToday: sameDay(day, now)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              LegendDot(color: AppColors.rose, label: 'Period'),
              LegendDot(
                  color: AppColors.rose, label: 'Predicted', outlined: true),
              LegendDot(color: AppColors.mint, label: 'Fertile'),
              LegendDot(color: AppColors.gold, label: 'Ovulation'),
              LegendDot(color: AppColors.plum, label: 'Has notes'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _DayPanel(store: store, date: _selected),
      ],
    );
  }
}

class _DayPanel extends StatelessWidget {
  const _DayPanel({required this.store, required this.date});
  final CycleStore store;
  final DateTime date;

  String _kindLabel(DayKind k) {
    switch (k) {
      case DayKind.period:
        return 'Period day';
      case DayKind.predictedPeriod:
        return 'Predicted period';
      case DayKind.fertile:
        return 'Fertile window';
      case DayKind.ovulation:
        return 'Estimated ovulation';
      case DayKind.none:
        return 'No events';
    }
  }

  @override
  Widget build(BuildContext context) {
    final future = date.isAfter(today());
    final kind = store.kindOf(date);
    final isPeriod = kind == DayKind.period;
    final log = store.logFor(date);
    final mood = moodById(log?.mood);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat('EEEE, MMM d').format(date),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: context.inkColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(_kindLabel(kind), style: TextStyle(color: context.mutedColor)),
          const SizedBox(height: 16),
          if (future)
            Text(
              'This day is in the future. You can log it once it arrives.',
              style: TextStyle(color: context.mutedColor),
            )
          else
            Row(
              children: [
                Expanded(
                  child: isPeriod
                      ? OutlinedButton.icon(
                          onPressed: () => runWithUndo(
                            context,
                            store,
                            'Removed from your period',
                            () => store.togglePeriodDay(date),
                          ),
                          icon: const Icon(PhosphorIconsBold.x, size: 20),
                          label: const Text('Remove'),
                        )
                      : FilledButton.icon(
                          onPressed: () => runWithUndo(
                            context,
                            store,
                            'Marked as a period day',
                            () => store.togglePeriodDay(date),
                          ),
                          icon: const Icon(PhosphorIconsFill.drop, size: 20),
                          label: const Text('Period'),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => showLogSheet(context, store, date),
                    icon: const Icon(PhosphorIconsFill.heart, size: 20),
                    label: Text(log == null ? 'Log' : 'Edit log'),
                  ),
                ),
              ],
            ),
          if (log != null) ...[
            const SizedBox(height: 16),
            if (mood != null)
              EmojiLabel(
                mood.emoji,
                mood.label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.inkColor,
                ),
              ),
            if (log.symptoms.isNotEmpty) ...[
              const SizedBox(height: 8),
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
              const SizedBox(height: 8),
              Text(log.note, style: TextStyle(color: context.mutedColor)),
            ],
          ],
        ],
      ),
    );
  }
}
