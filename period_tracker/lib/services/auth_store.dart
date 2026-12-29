import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'storage.dart';

/// A local account that lives only on this device.
///
/// This is a privacy lock, not a cloud account: there is no server, so
/// nothing is sent anywhere and a forgotten password cannot be recovered
/// (the only way back in is to erase the account). The password is never
/// stored; only a salted, repeatedly hashed digest is.
class AuthStore extends ChangeNotifier {
  AuthStore({Storage? storage})
      : _storage = storage ?? PrefsStorage(key: 'account_v1');

  final Storage _storage;

  String? _name;
  String? _email;
  String? _salt;
  String? _hash;
  bool _signedIn = false;
  bool _guest = false;

  String? get name => _name;
  String? get email => _email;
  bool get hasAccount => _hash != null;
  bool get isGuest => _guest;

  /// True when the app should show its content instead of the login screen.
  bool get ready => _signedIn || _guest;

  Future<void> load() async {
    final m = tryDecodeMap(await _storage.read());
    if (m == null) return;
    _name = m['name'] as String?;
    _email = m['email'] as String?;
    _salt = m['salt'] as String?;
    _hash = m['hash'] as String?;
    _signedIn = m['signedIn'] == true && _hash != null;
    _guest = m['guest'] == true;
  }

  static String normalizeEmail(String e) => e.trim().toLowerCase();

  static bool isValidEmail(String e) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(e.trim());

  static String _digest(String password, String salt) {
    var bytes = Uint8List.fromList(utf8.encode('$salt:$password'));
    for (var i = 0; i < 20000; i++) {
      bytes = Uint8List.fromList(sha256.convert(bytes).bytes);
    }
    return base64.encode(bytes);
  }

  static String _newSalt() {
    final r = Random.secure();
    return base64.encode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  /// Returns an error message, or null on success.
  Future<String?> signUp(String name, String email, String password) async {
    if (name.trim().isEmpty) return 'Please tell me your name.';
    if (!isValidEmail(email)) return 'That email does not look right.';
    if (password.length < 6) return 'Use at least 6 characters.';
    _name = name.trim();
    _email = normalizeEmail(email);
    _salt = _newSalt();
    _hash = _digest(password, _salt!);
    _signedIn = true;
    _guest = false;
    await _save();
    notifyListeners();
    return null;
  }

  /// Returns an error message, or null on success.
  Future<String?> signIn(String email, String password) async {
    if (!hasAccount) return 'No account on this phone yet. Create one first.';
    if (normalizeEmail(email) != _email || _digest(password, _salt!) != _hash) {
      return 'Email or password is incorrect.';
    }
    _signedIn = true;
    _guest = false;
    await _save();
    notifyListeners();
    return null;
  }

  Future<void> continueAsGuest() async {
    _guest = true;
    _signedIn = false;
    await _save();
    notifyListeners();
  }

  Future<void> signOut() async {
    _signedIn = false;
    _guest = false;
    await _save();
    notifyListeners();
  }

  /// Erases the account (not the cycle data) so a new one can be created.
  Future<void> deleteAccount() async {
    _name = _email = _salt = _hash = null;
    _signedIn = _guest = false;
    await _storage.clear();
    notifyListeners();
  }

  Future<void> _save() => _storage.write(json.encode({
        'name': _name,
        'email': _email,
        'salt': _salt,
        'hash': _hash,
        'signedIn': _signedIn,
        'guest': _guest,
      }));
}
