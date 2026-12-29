import 'package:flutter/material.dart';
import '../theme/ph.dart';
import 'package:flutter/services.dart';

import '../services/app_lock.dart';
import '../services/auth_store.dart';
import '../services/reminders.dart';
import '../services/report.dart';
import '../utils/date_utils.dart';
import 'package:printing/printing.dart';
import '../widgets/privacy_cards.dart';
import '../services/cycle_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.auth,
    required this.lock,
    required this.reminders,
    required this.notifier,
    required this.onRemindersChanged,
  });
  final CycleStore store;
  final AuthStore auth;
  final AppLock lock;
  final ReminderStore reminders;
  final Notifier notifier;
  final VoidCallback onRemindersChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double? _dragCycle;
  double? _dragPeriod;

  CycleStore get store => widget.store;

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete all data?'),
        content: const Text(
          'This permanently deletes your period history, logs and settings '
          'from this device. It cannot be undone.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.roseDeep)),
          ),
        ],
      ),
    );
    if (ok == true) await store.clearAll();
  }

  Future<void> _startPregnancy() async {
    final byDue = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Pregnancy mode'),
        content: const Text(
          'Dot will pause period predictions and reminders and show your '
          'pregnancy week instead. Which date do you know?',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Last period')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Due date')),
        ],
      ),
    );
    if (byDue == null || !mounted) return;
    final t = today();
    final picked = await showDatePicker(
      context: context,
      initialDate: byDue ? addDays(t, 140) : addDays(t, -28),
      firstDate: byDue ? t : addDays(t, -280),
      lastDate: byDue ? addDays(t, 290) : t,
      helpText: byDue ? 'Expected due date' : 'First day of your last period',
    );
    if (picked == null || !mounted) return;
    final ok = byDue
        ? store.startPregnancyFromDueDate(picked)
        : store.startPregnancy(picked);
    if (!ok) showInfoSnack(context, 'That date does not look right.');
  }

  Future<void> _shareReport() async {
    try {
      final bytes = await buildDoctorReport(store);
      await Printing.sharePdf(bytes: bytes, filename: 'cycle-summary.pdf');
    } catch (_) {
      if (mounted) showInfoSnack(context, 'Could not create the report.');
    }
  }

  Future<void> _export() async {
    await Clipboard.setData(ClipboardData(text: store.toJsonString()));
    if (mounted) {
      showInfoSnack(context,
          'Backup copied. Paste it somewhere safe, like a private note.');
    }
  }

  Future<void> _import() async {
    final controller = TextEditingController();
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setLocal) => AlertDialog(
          title: const Text('Restore backup'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                  'Paste a backup you copied earlier. This replaces your current data.'),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 5,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                if (store.restoreFromJson(controller.text.trim())) {
                  Navigator.pop(c, true);
                } else {
                  setLocal(() => error = 'That does not look like a backup.');
                }
              },
              child: const Text('Restore'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (ok == true && mounted) showInfoSnack(context, 'Backup restored.');
  }

  @override
  Widget build(BuildContext context) {
    final cycle = _dragCycle ?? store.cycleLength.toDouble();
    final period = _dragPeriod ?? store.periodLength.toDouble();
    final learned = store.learnFromHistory && store.cycleLengths.length >= 2;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _AccountCard(auth: widget.auth),
        const SectionTitle('Privacy & security'),
        PrivacyCard(lock: widget.lock),
        const SectionTitle('Reminders'),
        RemindersCard(
          settings: widget.reminders,
          notifier: widget.notifier,
          onChanged: widget.onRemindersChanged,
        ),
        const SectionTitle('Your cycle'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SliderRow(
                icon: PhosphorIconsRegular.arrowsClockwise,
                label: 'Cycle length',
                valueText: '${cycle.round()} days',
                child: Slider(
                  min: 20,
                  max: 45,
                  divisions: 25,
                  value: cycle,
                  label: '${cycle.round()}',
                  onChanged: (v) => setState(() => _dragCycle = v),
                  onChangeEnd: (v) {
                    store.setCycleLength(v.round());
                    setState(() => _dragCycle = null);
                  },
                ),
              ),
              _SliderRow(
                icon: PhosphorIconsFill.drop,
                label: 'Period length',
                valueText: '${period.round()} days',
                child: Slider(
                  min: 2,
                  max: 10,
                  divisions: 8,
                  value: period,
                  label: '${period.round()}',
                  onChanged: (v) => setState(() => _dragPeriod = v),
                  onChangeEnd: (v) {
                    store.setPeriodLength(v.round());
                    setState(() => _dragPeriod = null);
                  },
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.rose,
                title: const Text('Learn from my history'),
                subtitle: Text(
                  learned
                      ? 'Predictions use your real average: ${store.effectiveCycleLength}-day cycles.'
                      : 'Once you log 3 periods, predictions adapt to you.',
                ),
                value: store.learnFromHistory,
                onChanged: store.setLearn,
              ),
            ],
          ),
        ),
        const SectionTitle('Pregnancy'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: SwitchListTile(
            secondary:
                const Icon(PhosphorIconsFill.heart, color: AppColors.mint),
            title: const Text('Pregnancy mode'),
            subtitle: Text(store.pregnant
                ? 'On: week ${store.pregnancyWeek}'
                : 'Track weeks and due date instead of periods'),
            value: store.pregnant,
            onChanged: (v) => v ? _startPregnancy() : store.endPregnancy(),
          ),
        ),
        const SectionTitle('Appearance'),
        AppCard(
          child: Wrap(
            spacing: 8,
            children: [
              for (final o in const [
                ['system', 'System', PhosphorIconsRegular.circleHalf],
                ['light', 'Light', PhosphorIconsRegular.sun],
                ['dark', 'Dark', PhosphorIconsRegular.moon],
              ])
                ChoiceChip(
                  avatar: Icon(o[2] as IconData, size: 18),
                  label: Text(o[1] as String),
                  selected: store.themeModeName == o[0],
                  onSelected: (_) => store.setThemeMode(o[0] as String),
                ),
            ],
          ),
        ),
        const SectionTitle('Your data'),
        AppCard(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(PhosphorIconsRegular.filePdf,
                    color: AppColors.rose),
                title: const Text('Doctor report (PDF)'),
                subtitle: const Text('A summary you can show or send'),
                onTap: _shareReport,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(PhosphorIconsRegular.copy),
                title: const Text('Copy backup'),
                subtitle: const Text('Copies all your data as text'),
                onTap: _export,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(PhosphorIconsRegular.clockCounterClockwise),
                title: const Text('Restore backup'),
                onTap: _import,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(PhosphorIconsRegular.trash,
                    color: AppColors.roseDeep),
                title: const Text('Delete all data',
                    style: TextStyle(color: AppColors.roseDeep)),
                onTap: _confirmClear,
              ),
            ],
          ),
        ),
        const SectionTitle('About'),
        AppCard(
          child: Text(
            '🔒 Everything stays on this device. Nothing is uploaded.\n\n'
            'Predictions are estimates based on the dates you log. They are '
            'not medical advice and must not be used as contraception. '
            'Talk to a doctor if your cycles change suddenly.',
            style: TextStyle(height: 1.4, color: context.mutedColor),
          ),
        ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.icon,
    required this.label,
    required this.valueText,
    required this.child,
  });

  final IconData icon;
  final String label;
  final String valueText;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.rose),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: context.inkColor)),
            ),
            Text(valueText,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.rose)),
          ],
        ),
        child,
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.auth});
  final AuthStore auth;

  @override
  Widget build(BuildContext context) {
    final guest = auth.isGuest;
    final name = guest ? 'Guest' : (auth.name ?? 'You');
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.rose, AppColors.plum],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.rose.withAlpha(80),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white.withAlpha(70),
            child: Text(
              name.characters.first.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
                Text(
                  guest ? 'Not signed in' : (auth.email ?? ''),
                  style: TextStyle(color: Colors.white.withAlpha(220)),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: auth.signOut,
            icon: const Icon(PhosphorIconsBold.signOut, size: 18),
            label: Text(guest ? 'Sign in' : 'Sign out'),
          ),
        ],
      ),
    );
  }
}
