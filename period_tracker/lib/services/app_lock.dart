import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import 'secret_hash.dart';
import 'storage.dart';

/// Fingerprint / face check. Replaceable so tests never touch the platform.
abstract class Biometrics {
  Future<bool> available();
  Future<bool> authenticate(String reason);
}

class DeviceBiometrics implements Biometrics {
  final _auth = LocalAuthentication();

  @override
  Future<bool> available() async {
    try {
      return await _auth.canCheckBiometrics &&
          (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
      );
    } catch (_) {
      return false;
    }
  }
}

class NoBiometrics implements Biometrics {
  @override
  Future<bool> available() async => false;
  @override
  Future<bool> authenticate(String reason) async => false;
}

/// Hides the app in the recent-apps switcher and blocks screenshots.
class PrivacyScreen {
  static const _channel = MethodChannel('period_tracker/privacy');
  static Future<void> setSecure(bool on) async {
    try {
      await _channel.invokeMethod('setSecure', on);
    } catch (_) {
      // Not supported on this platform (web, tests): ignore.
    }
  }
}

/// A PIN lock (4 to 6 digits) with optional biometric unlock.
class AppLock extends ChangeNotifier {
  AppLock(
      {Storage? storage,
      Biometrics? biometrics,
      this.timeout = const Duration(seconds: 30)})
      : _storage = storage ?? PrefsStorage(key: 'app_lock_v1'),
        _bio = biometrics ?? NoBiometrics();

  final Storage _storage;
  final Biometrics _bio;

  /// How long the app may stay in the background before it locks again.
  final Duration timeout;

  String? _salt;
  String? _hash;
  bool _useBiometrics = false;
  bool _hideContent = true;
  bool _locked = false;
  int _failures = 0;
  DateTime? _blockedUntil;
  DateTime? _leftAt;

  bool get enabled => _hash != null;
  bool get locked => enabled && _locked;
  bool get useBiometrics => _useBiometrics;
  bool get hideContent => _hideContent;
  int get failures => _failures;

  /// Seconds the keypad stays blocked after repeated wrong PINs.
  int blockedSeconds(DateTime now) {
    final b = _blockedUntil;
    if (b == null || !b.isAfter(now)) return 0;
    return b.difference(now).inSeconds + 1;
  }

  Future<bool> biometricsAvailable() => _bio.available();

  Future<void> load() async {
    final m = tryDecodeMap(await _storage.read());
    if (m != null) {
      _salt = m['salt'] as String?;
      _hash = m['hash'] as String?;
      _useBiometrics = m['bio'] == true;
      _hideContent = m['hide'] != false;
    }
    _locked = enabled; // start every launch locked
    await _applyPrivacy();
  }

  static bool isValidPin(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin);

  Future<String?> setPin(String pin) async {
    if (!isValidPin(pin)) return 'Use 4 to 6 digits.';
    _salt = newSalt();
    _hash = hashSecret(pin, _salt!);
    _locked = false;
    _failures = 0;
    await _save();
    await _applyPrivacy();
    notifyListeners();
    return null;
  }

  /// Turning the lock off needs the current PIN.
  Future<bool> disable(String pin) async {
    if (!_matches(pin)) return false;
    _salt = _hash = null;
    _useBiometrics = false;
    _locked = false;
    await _save();
    await _applyPrivacy();
    notifyListeners();
    return true;
  }

  Future<void> setBiometrics(bool on) async {
    _useBiometrics = on && await _bio.available();
    await _save();
    notifyListeners();
  }

  Future<void> setHideContent(bool on) async {
    _hideContent = on;
    await _save();
    await _applyPrivacy();
    notifyListeners();
  }

  bool _matches(String pin) =>
      _hash != null && hashSecret(pin, _salt!) == _hash;

  /// Returns true on success. Five wrong PINs block the keypad for a while,
  /// and the wait grows with every further mistake.
  bool unlockWithPin(String pin, {DateTime? now}) {
    final t = now ?? DateTime.now();
    if (blockedSeconds(t) > 0) return false;
    if (_matches(pin)) {
      _failures = 0;
      _blockedUntil = null;
      _locked = false;
      notifyListeners();
      return true;
    }
    _failures++;
    if (_failures >= 5) {
      final wait = 30 * (1 << ((_failures - 5).clamp(0, 6)));
      _blockedUntil = t.add(Duration(seconds: wait));
    }
    notifyListeners();
    return false;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!enabled || !_useBiometrics) return false;
    final ok = await _bio.authenticate('Unlock your diary');
    if (ok) {
      _failures = 0;
      _locked = false;
      notifyListeners();
    }
    return ok;
  }

  void lock() {
    if (!enabled || _locked) return;
    _locked = true;
    notifyListeners();
  }

  /// Call when the app goes to the background / returns.
  void appPaused([DateTime? now]) => _leftAt = now ?? DateTime.now();

  void appResumed([DateTime? now]) {
    final left = _leftAt;
    _leftAt = null;
    if (left != null && (now ?? DateTime.now()).difference(left) >= timeout) {
      lock();
    }
  }

  Future<void> _applyPrivacy() =>
      PrivacyScreen.setSecure(enabled && _hideContent);

  Future<void> _save() => _storage.write(json.encode({
        'salt': _salt,
        'hash': _hash,
        'bio': _useBiometrics,
        'hide': _hideContent,
      }));
}
