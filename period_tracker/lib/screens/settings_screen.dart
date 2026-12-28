import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/cycle_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});
  final CycleStore store;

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
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SliderRow(
                icon: Icons.loop_rounded,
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
                icon: Icons.water_drop_rounded,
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
        const SectionTitle('Appearance'),
        AppCard(
          child: Wrap(
            spacing: 8,
            children: [
              for (final o in const [
                ['system', 'System', Icons.brightness_auto_rounded],
                ['light', 'Light', Icons.light_mode_rounded],
                ['dark', 'Dark', Icons.dark_mode_rounded],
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
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Copy backup'),
                subtitle: const Text('Copies all your data as text'),
                onTap: _export,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.restore_rounded),
                title: const Text('Restore backup'),
                onTap: _import,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_forever_rounded,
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
