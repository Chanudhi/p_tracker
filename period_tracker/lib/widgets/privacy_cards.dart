import 'package:flutter/material.dart';
import 'mascot.dart';
import 'popups.dart';
import 'package:flutter/services.dart';

import '../services/app_lock.dart';
import '../services/reminders.dart';
import '../theme/app_theme.dart';
import '../theme/ph.dart';
import 'common.dart';

/// Asks for a PIN (twice when [confirm] is true). Returns it, or null.
Future<String?> _askPin(BuildContext context,
    {required String title, bool confirm = false, String? hint}) {
  final a = TextEditingController();
  final b = TextEditingController();
  String? error;
  return showDotCard<String>(
    context,
    builder: (c) => StatefulBuilder(
      builder: (c, setLocal) {
        Widget field(TextEditingController ctl, String label) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextField(
                controller: ctl,
                obscureText: true,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: label, counterText: ''),
              ),
            );
        return DotDialog(
          title: title,
          message: hint,
          mood: MascotMood.cozy,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              field(a, confirm ? 'New PIN (4 to 6 digits)' : 'PIN'),
              if (confirm) field(b, 'Repeat PIN'),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.roseDeep,
                          fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          actions: [
            DotButton('OK', primary: true, onPressed: () {
              if (confirm) {
                if (!AppLock.isValidPin(a.text)) {
                  setLocal(() => error = 'Use 4 to 6 digits.');
                  return;
                }
                if (a.text != b.text) {
                  setLocal(() => error = 'The two PINs do not match.');
                  return;
                }
              }
              Navigator.pop(c, a.text);
            }),
            DotButton('Cancel', onPressed: () => Navigator.pop(c)),
          ],
        );
      },
    ),
  ).whenComplete(() {
    a.dispose();
    b.dispose();
  });
}

class PrivacyCard extends StatelessWidget {
  const PrivacyCard({super.key, required this.lock});
  final AppLock lock;

  Future<void> _toggle(BuildContext context, bool on) async {
    if (on) {
      final pin = await _askPin(context, title: 'Create a PIN', confirm: true);
      if (pin != null) await lock.setPin(pin);
    } else {
      final pin = await _askPin(context,
          title: 'Turn off app lock', hint: 'Enter your current PIN.');
      if (pin == null) return;
      final ok = await lock.disable(pin);
      if (!ok && context.mounted) {
        showInfoSnack(context, 'That PIN is not correct.');
      }
    }
  }

  Future<void> _change(BuildContext context) async {
    final old = await _askPin(context, title: 'Current PIN');
    if (old == null) return;
    if (!lock.unlockWithPin(old)) {
      if (context.mounted) showInfoSnack(context, 'That PIN is not correct.');
      return;
    }
    if (!context.mounted) return;
    final pin = await _askPin(context, title: 'New PIN', confirm: true);
    if (pin != null) await lock.setPin(pin);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: lock,
      builder: (context, _) => AppCard(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        child: Column(
          children: [
            SwitchListTile(
              secondary:
                  const Icon(PhosphorIconsRegular.lock, color: AppColors.rose),
              title: const Text('App lock'),
              subtitle: const Text('Ask for a PIN when you open the app'),
              value: lock.enabled,
              onChanged: (v) => _toggle(context, v),
            ),
            if (lock.enabled) ...[
              FutureBuilder<bool>(
                future: lock.biometricsAvailable(),
                builder: (context, snap) => SwitchListTile(
                  secondary: const Icon(PhosphorIconsRegular.fingerprint,
                      color: AppColors.lavender),
                  title: const Text('Unlock with fingerprint'),
                  subtitle: Text(snap.data == false
                      ? 'No fingerprint or face set up on this phone'
                      : 'Faster than typing your PIN'),
                  value: lock.useBiometrics,
                  onChanged: snap.data == true ? lock.setBiometrics : null,
                ),
              ),
              SwitchListTile(
                secondary: const Icon(PhosphorIconsRegular.eyeSlash,
                    color: AppColors.mint),
                title: const Text('Hide in app switcher'),
                subtitle: const Text('Also blocks screenshots'),
                value: lock.hideContent,
                onChanged: lock.setHideContent,
              ),
              ListTile(
                leading: const Icon(PhosphorIconsRegular.lockKey,
                    color: AppColors.gold),
                title: const Text('Change PIN'),
                onTap: () => _change(context),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(PhosphorIconsRegular.shieldCheck,
                      size: 18, color: context.mutedColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your data is encrypted on this phone and never uploaded.',
                      style: TextStyle(fontSize: 12, color: context.mutedColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RemindersCard extends StatelessWidget {
  const RemindersCard({
    super.key,
    required this.settings,
    required this.notifier,
    required this.onChanged,
  });
  final ReminderStore settings;
  final Notifier notifier;

  /// Called after any change so notifications can be rescheduled.
  final VoidCallback onChanged;

  Future<void> _set(BuildContext context, Future<void> Function() change,
      {bool needsPermission = false}) async {
    if (needsPermission && !await notifier.requestPermission()) {
      if (context.mounted) {
        showInfoSnack(context,
            'Notifications are blocked. Allow them in the phone settings.');
      }
      return;
    }
    await change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final s = settings;
        final time = TimeOfDay(hour: s.dailyHour, minute: s.dailyMinute);
        return AppCard(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
          child: Column(
            children: [
              SwitchListTile(
                secondary:
                    const Icon(PhosphorIconsFill.drop, color: AppColors.rose),
                title: const Text('Period coming up'),
                subtitle: Text(
                    '${s.daysBefore} day${s.daysBefore == 1 ? '' : 's'} before, at 9:00'),
                value: s.periodDue,
                onChanged: (v) => _set(
                    context, () => settings.update(periodDue: v),
                    needsPermission: v),
              ),
              if (s.periodDue)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Slider(
                          min: 1,
                          max: 7,
                          divisions: 6,
                          value: s.daysBefore.toDouble(),
                          label: '${s.daysBefore}',
                          onChanged: (v) =>
                              settings.update(daysBefore: v.round()),
                          onChangeEnd: (_) => onChanged(),
                        ),
                      ),
                      Text('${s.daysBefore} d',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.rose)),
                    ],
                  ),
                ),
              SwitchListTile(
                secondary: const Icon(PhosphorIconsRegular.sparkle,
                    color: AppColors.lavender),
                title: const Text('Daily check-in'),
                subtitle: Text('Every day at ${time.format(context)}'),
                value: s.daily,
                onChanged: (v) => _set(context, () => settings.update(daily: v),
                    needsPermission: v),
              ),
              if (s.daily)
                ListTile(
                  leading: const Icon(PhosphorIconsRegular.clock,
                      color: AppColors.mint),
                  title: const Text('Reminder time'),
                  trailing: Text(time.format(context),
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, color: AppColors.rose)),
                  onTap: () async {
                    final t = await showDotTimePicker(context, initial: time);
                    if (t != null) {
                      await settings.update(
                          dailyHour: t.hour, dailyMinute: t.minute);
                      onChanged();
                    }
                  },
                ),
              ListTile(
                leading: const Icon(PhosphorIconsRegular.bellRinging,
                    color: AppColors.plum),
                title: const Text('Send a test reminder'),
                subtitle: const Text('Preview how reminders look'),
                onTap: () async {
                  final ok = await notifier.requestPermission();
                  if (!ok) {
                    if (context.mounted) {
                      showInfoSnack(context,
                          'Notifications are off for this app in Android settings.');
                    }
                    return;
                  }
                  final d = settings.discreet;
                  await notifier.showNow(
                    d ? 'Dot' : 'Psst, Dot here',
                    d
                        ? 'You have a reminder.'
                        : 'This is what your reminders look like. Hi!',
                  );
                },
              ),
              SwitchListTile(
                secondary: const Icon(PhosphorIconsRegular.eyeSlash,
                    color: AppColors.gold),
                title: const Text('Discreet wording'),
                subtitle:
                    const Text('Notifications just say "You have a reminder"'),
                value: s.discreet,
                onChanged: (v) =>
                    _set(context, () => settings.update(discreet: v)),
              ),
            ],
          ),
        );
      },
    );
  }
}
