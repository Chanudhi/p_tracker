import 'package:flutter/material.dart';
import '../theme/ph.dart';

import '../services/auth_store.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';
import '../widgets/mascot.dart';

/// Sign in / create account. The account is stored only on this phone.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});
  final AuthStore auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _signUp = !widget.auth.hasAccount;
  bool _hide = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    // Let the loader paint before the (CPU-bound) password hashing runs.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final err = _signUp
        ? await widget.auth.signUp(_name.text, _email.text, _password.text)
        : await widget.auth.signIn(_email.text, _password.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  Future<void> _forgot() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Forgot your password?'),
        content: const Text(
          'Your account only exists on this phone, so there is no email '
          'reset. You can erase this account and create a new one. Your '
          'cycle data is not deleted.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Erase account',
                style: TextStyle(color: AppColors.roseDeep)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.auth.deleteAccount();
      if (mounted) setState(() => _signUp = true);
    }
  }

  InputDecoration _dec(String label, IconData icon, {Widget? suffix}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    );
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.rose),
      suffixIcon: suffix,
      filled: true,
      fillColor: context.cardColor,
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.rose, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SoftBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _form,
                  child: Column(
                    children: [
                      const FadeSlideIn(
                        child: Mascot(size: 150, mood: MascotMood.wave),
                      ),
                      FadeSlideIn(
                        index: 1,
                        child: Text(
                          _signUp ? 'Create your account' : 'Welcome back!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: context.inkColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      FadeSlideIn(
                        index: 2,
                        child: Text(
                          _signUp
                              ? 'Saved only on this phone. No cloud, no ads.'
                              : 'Sign in to open your cycle diary.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.mutedColor),
                        ),
                      ),
                      const SizedBox(height: 22),
                      FadeSlideIn(
                        index: 3,
                        child: _ModeToggle(
                          signUp: _signUp,
                          enabled: !_busy,
                          onChanged: (v) => setState(() {
                            _signUp = v;
                            _error = null;
                          }),
                        ),
                      ),
                      const SizedBox(height: 18),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        child: Column(
                          children: [
                            if (_signUp) ...[
                              TextFormField(
                                controller: _name,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: _dec('Your name',
                                    PhosphorIconsRegular.smileyWink),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Please tell me your name'
                                        : null,
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              autocorrect: false,
                              textInputAction: TextInputAction.next,
                              decoration: _dec(
                                  'Email', PhosphorIconsRegular.envelopeSimple),
                              validator: (v) => AuthStore.isValidEmail(v ?? '')
                                  ? null
                                  : 'Enter a valid email',
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _password,
                              obscureText: _hide,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: _dec(
                                'Password',
                                PhosphorIconsRegular.lockKey,
                                suffix: IconButton(
                                  tooltip:
                                      _hide ? 'Show password' : 'Hide password',
                                  icon: Icon(_hide
                                      ? PhosphorIconsRegular.eye
                                      : PhosphorIconsRegular.eyeSlash),
                                  onPressed: () =>
                                      setState(() => _hide = !_hide),
                                ),
                              ),
                              validator: (v) => (v == null || v.length < 6)
                                  ? 'Use at least 6 characters'
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: _error == null
                            ? const SizedBox(height: 12)
                            : Padding(
                                key: ValueKey(_error),
                                padding: const EdgeInsets.only(top: 12),
                                child: Row(
                                  children: [
                                    const Icon(PhosphorIconsFill.warningCircle,
                                        color: AppColors.roseDeep, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(_error!,
                                          style: const TextStyle(
                                              color: AppColors.roseDeep)),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: const LinearGradient(
                              colors: [AppColors.rose, AppColors.plum],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.rose.withAlpha(90),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              minimumSize: const Size.fromHeight(54),
                            ),
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const DropLoader(
                                    size: 8,
                                    colors: [
                                      Colors.white,
                                      Colors.white70,
                                      Colors.white
                                    ],
                                  )
                                : Text(_signUp ? 'Create account' : 'Sign in'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (!_signUp && widget.auth.hasAccount)
                        TextButton(
                          onPressed: _busy ? null : _forgot,
                          child: const Text('Forgot password?'),
                        ),
                      TextButton.icon(
                        onPressed: _busy ? null : widget.auth.continueAsGuest,
                        icon: const Icon(PhosphorIconsRegular.userCircle),
                        label: const Text('Continue as guest'),
                      ),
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
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({
    required this.signUp,
    required this.onChanged,
    required this.enabled,
  });
  final bool signUp;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, bool value, IconData icon) {
      final selected = signUp == value;
      return Expanded(
        child: GestureDetector(
          onTap: enabled ? () => onChanged(value) : null,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: selected
                  ? const LinearGradient(
                      colors: [AppColors.rose, AppColors.plum])
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 18,
                    color: selected ? Colors.white : context.mutedColor),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : context.mutedColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          tab('Sign in', false, PhosphorIconsRegular.signIn),
          tab('Sign up', true, PhosphorIconsRegular.sparkle),
        ],
      ),
    );
  }
}
