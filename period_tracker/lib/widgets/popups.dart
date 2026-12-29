import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../theme/app_theme.dart';
import '../theme/ph.dart';
import '../utils/date_utils.dart';
import 'mascot.dart';

/// Opens [builder] as a Dot-styled card: a soft blurred backdrop, and a card
/// that pops in with a little bounce. Returns whatever the card pops with.
Future<T?> showDotCard<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: 'Close',
    barrierColor: const Color(0xFF2A1630).withAlpha(120),
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (c, _, __) => SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Material(
            type: MaterialType.transparency,
            child: builder(c),
          ),
        ),
      ),
    ),
    transitionBuilder: (c, anim, _, child) {
      final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: ScaleTransition(scale: curved, child: child),
      );
    },
  );
}

/// The card itself: Dot peeks over the top edge, then title, text and buttons.
class DotDialog extends StatelessWidget {
  const DotDialog({
    super.key,
    required this.title,
    this.message,
    this.content,
    this.mood = MascotMood.happy,
    this.accent = AppColors.rose,
    required this.actions,
  });

  final String title;
  final String? message;
  final Widget? content;
  final MascotMood mood;
  final Color accent;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: w > 460 ? 400 : double.infinity),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 44),
            padding: const EdgeInsets.fromLTRB(22, 56, 22, 20),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: accent.withAlpha(60), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: accent.withAlpha(70),
                  blurRadius: 36,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: context.inkColor,
                    ),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 14, height: 1.45, color: context.mutedColor),
                    ),
                  ],
                  if (content != null) ...[
                    const SizedBox(height: 14),
                    content!,
                  ],
                  const SizedBox(height: 20),
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    actions[i],
                  ],
                ],
              ),
            ),
          ),
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.cardColor,
              border: Border.all(color: accent.withAlpha(60), width: 1.5),
              boxShadow: [
                BoxShadow(color: accent.withAlpha(60), blurRadius: 18),
              ],
            ),
            child: Center(child: Mascot(mood: mood, size: 66)),
          ),
        ],
      ),
    );
  }
}

/// Pill-shaped button used in Dot cards.
class DotButton extends StatelessWidget {
  const DotButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.primary = false,
    this.destructive = false,
  });
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.roseDeep : AppColors.rose;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(40));
    const pad = EdgeInsets.symmetric(vertical: 14);
    final text = TextStyle(
        fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 15);
    if (primary) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            padding: pad,
            shape: shape,
            textStyle: text),
        child: Text(label),
      );
    }
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
          foregroundColor: destructive ? color : context.mutedColor,
          padding: pad,
          shape: shape,
          textStyle: text),
      child: Text(label),
    );
  }
}

/// Yes/no style question. Returns true for the main button, false for the
/// second one and null when dismissed.
Future<bool?> showDotConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String yes,
  String no = 'Cancel',
  bool destructive = false,
  MascotMood mood = MascotMood.worried,
}) {
  return showDotCard<bool>(
    context,
    builder: (c) => DotDialog(
      title: title,
      message: message,
      mood: mood,
      accent: destructive ? AppColors.roseDeep : AppColors.rose,
      actions: [
        DotButton(yes,
            primary: true,
            destructive: destructive,
            onPressed: () => Navigator.pop(c, true)),
        DotButton(no, onPressed: () => Navigator.pop(c, false)),
      ],
    ),
  );
}

/// A date picker in the app's own style. Returns a date-only value or null.
Future<DateTime?> showDotDatePicker(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
  required String title,
}) {
  return showDotCard<DateTime>(
    context,
    builder: (c) => _DatePickerCard(
        initial: initial, first: first, last: last, title: title),
  );
}

class _DatePickerCard extends StatefulWidget {
  const _DatePickerCard({
    required this.initial,
    required this.first,
    required this.last,
    required this.title,
  });
  final DateTime initial, first, last;
  final String title;

  @override
  State<_DatePickerCard> createState() => _DatePickerCardState();
}

class _DatePickerCardState extends State<_DatePickerCard> {
  late DateTime _selected = dateOnly(widget.initial);
  late DateTime _focused = dateOnly(widget.initial);

  @override
  Widget build(BuildContext context) {
    final first = dateOnly(widget.first);
    final last = dateOnly(widget.last);
    TextStyle day(Color c, {FontWeight w = FontWeight.w500}) =>
        TextStyle(fontFamily: 'Poppins', color: c, fontWeight: w, fontSize: 14);
    return DotDialog(
      title: widget.title,
      mood: MascotMood.sparkle,
      content: TableCalendar<void>(
        firstDay: first,
        lastDay: last,
        focusedDay: _focused.isBefore(first)
            ? first
            : (_focused.isAfter(last) ? last : _focused),
        calendarFormat: CalendarFormat.month,
        availableCalendarFormats: const {CalendarFormat.month: 'Month'},
        startingDayOfWeek: StartingDayOfWeek.monday,
        rowHeight: 42,
        selectedDayPredicate: (d) => sameDay(d, _selected),
        onDaySelected: (s, f) => setState(() {
          _selected = dateOnly(s);
          _focused = f;
        }),
        onPageChanged: (f) => _focused = f,
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          headerPadding: const EdgeInsets.only(bottom: 6),
          titleTextStyle: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.inkColor),
          leftChevronIcon:
              Icon(PhosphorIconsBold.caretLeft, color: context.inkColor),
          rightChevronIcon:
              Icon(PhosphorIconsBold.caretRight, color: context.inkColor),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: TextStyle(color: context.mutedColor, fontSize: 11),
          weekendStyle: TextStyle(color: context.mutedColor, fontSize: 11),
        ),
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          defaultTextStyle: day(context.inkColor),
          weekendTextStyle: day(context.inkColor),
          disabledTextStyle: day(context.mutedColor.withAlpha(90)),
          todayTextStyle: day(AppColors.rose, w: FontWeight.w800),
          todayDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.rose, width: 1.5),
          ),
          selectedTextStyle: day(Colors.white, w: FontWeight.w800),
          selectedDecoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
                colors: [AppColors.rose, AppColors.plum],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
          ),
        ),
      ),
      actions: [
        DotButton('Done',
            primary: true, onPressed: () => Navigator.pop(context, _selected)),
        DotButton('Cancel', onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}

/// A time picker made of two scroll wheels and an AM/PM switch.
Future<TimeOfDay?> showDotTimePicker(
  BuildContext context, {
  required TimeOfDay initial,
}) {
  return showDotCard<TimeOfDay>(
    context,
    builder: (c) => _TimePickerCard(initial: initial),
  );
}

class _TimePickerCard extends StatefulWidget {
  const _TimePickerCard({required this.initial});
  final TimeOfDay initial;

  @override
  State<_TimePickerCard> createState() => _TimePickerCardState();
}

class _TimePickerCardState extends State<_TimePickerCard> {
  late int _hour12 =
      widget.initial.hourOfPeriod == 0 ? 12 : widget.initial.hourOfPeriod;
  late int _minute = widget.initial.minute;
  late bool _pm = widget.initial.period == DayPeriod.pm;
  late final _hCtl = FixedExtentScrollController(initialItem: _hour12 - 1);
  late final _mCtl = FixedExtentScrollController(initialItem: _minute);

  @override
  void dispose() {
    _hCtl.dispose();
    _mCtl.dispose();
    super.dispose();
  }

  Widget _wheel(FixedExtentScrollController ctl, int count, int offset,
      ValueChanged<int> onChanged) {
    return SizedBox(
      width: 78,
      height: 150,
      child: ListWheelScrollView.useDelegate(
        controller: ctl,
        itemExtent: 46,
        diameterRatio: 1.5,
        perspective: 0.004,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: (i) => setState(() => onChanged(i + offset)),
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: count,
          builder: (c, i) {
            final sel = (i + offset) == (count == 12 ? _hour12 : _minute);
            return Center(
              child: Text(
                (i + offset).toString().padLeft(2, '0'),
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: sel ? 30 : 22,
                  fontWeight: sel ? FontWeight.w800 : FontWeight.w500,
                  color: sel ? AppColors.rose : context.mutedColor,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _ampm(String label, bool value) {
    final on = _pm == value;
    return GestureDetector(
      onTap: () => setState(() => _pm = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 64,
        padding: const EdgeInsets.symmetric(vertical: 10),
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: on ? AppColors.rose : AppColors.rose.withAlpha(25),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            color: on ? Colors.white : AppColors.rose,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DotDialog(
      title: 'Pick a time',
      mood: MascotMood.cozy,
      content: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _wheel(_hCtl, 12, 1, (v) => _hour12 = v),
          Text(':',
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: context.inkColor)),
          _wheel(_mCtl, 60, 0, (v) => _minute = v),
          const SizedBox(width: 10),
          Column(children: [_ampm('AM', false), _ampm('PM', true)]),
        ],
      ),
      actions: [
        DotButton('Done', primary: true, onPressed: () {
          final h = (_hour12 % 12) + (_pm ? 12 : 0);
          Navigator.pop(context, TimeOfDay(hour: h, minute: _minute));
        }),
        DotButton('Cancel', onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}
