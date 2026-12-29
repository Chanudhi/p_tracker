import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'storage.dart';

/// Supplies the 256-bit data key.
abstract class KeyProvider {
  Future<Uint8List> key();
}

/// Keeps the key in the platform keystore (Android Keystore / iOS Keychain)
/// through flutter_secure_storage, so it never sits next to the data.
class SecureKeyProvider implements KeyProvider {
  SecureKeyProvider([FlutterSecureStorage? store])
      : _store = store ?? const FlutterSecureStorage();
  final FlutterSecureStorage _store;
  static const _name = 'period_tracker_data_key_v1';
  // One shared future, so several stores loading at once cannot each create
  // a different key.
  Future<Uint8List>? _pending;

  @override
  Future<Uint8List> key() => _pending ??= _load();

  Future<Uint8List> _load() async {
    final existing = await _store.read(key: _name);
    if (existing != null) return base64.decode(existing);
    final r = Random.secure();
    final fresh = Uint8List.fromList(List.generate(32, (_) => r.nextInt(256)));
    await _store.write(key: _name, value: base64.encode(fresh));
    return fresh;
  }
}

class MemoryKeyProvider implements KeyProvider {
  MemoryKeyProvider([Uint8List? key])
      : _key = key ?? Uint8List.fromList(List.generate(32, (i) => i + 1));
  final Uint8List _key;
  @override
  Future<Uint8List> key() async => _key;
}

/// Wraps any [Storage] so what is written to disk is AES-256-GCM ciphertext.
///
/// GCM also authenticates, so tampered data is rejected instead of being
/// read as garbage. Plaintext written by an earlier version of the app is
/// still readable and is encrypted in place the first time it is read.
class EncryptedStorage implements Storage {
  EncryptedStorage(this._inner, this._keys);
  final Storage _inner;
  final KeyProvider _keys;

  static const prefix = 'enc1:';

  Future<enc.Encrypter> _crypter() async =>
      enc.Encrypter(enc.AES(enc.Key(await _keys.key()), mode: enc.AESMode.gcm));

  Future<String> _encrypt(String plain) async {
    final iv = enc.IV.fromSecureRandom(12);
    final box = (await _crypter()).encrypt(plain, iv: iv);
    return '$prefix${iv.base64}:${box.base64}';
  }

  @override
  Future<String?> read() async {
    final raw = await _inner.read();
    if (raw == null) return null;
    if (!raw.startsWith(prefix)) {
      // Legacy plaintext: upgrade it right away.
      await _inner.write(await _encrypt(raw));
      return raw;
    }
    try {
      final parts = raw.substring(prefix.length).split(':');
      final iv = enc.IV.fromBase64(parts[0]);
      return (await _crypter())
          .decrypt(enc.Encrypted.fromBase64(parts[1]), iv: iv);
    } catch (_) {
      // Wrong key (for example after a reinstall) or tampered data.
      return null;
    }
  }

  @override
  Future<void> write(String value) async => _inner.write(await _encrypt(value));

  @override
  Future<void> clear() => _inner.clear();

  @override
  Future<String?> readLegacy() => _inner.readLegacy();
}
