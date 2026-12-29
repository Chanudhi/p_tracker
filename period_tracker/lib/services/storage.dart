import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Where the serialized app data lives. Abstracted so tests can use memory.
abstract class Storage {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();

  /// Data written by version 1 of the app (before the rewrite), if any.
  Future<String?> readLegacy() async => null;
}

class PrefsStorage implements Storage {
  PrefsStorage({String key = 'cycle_data_v2'}) : _key = key;

  final String _key;
  static const _legacyKey = 'periodData';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> write(String value) async =>
      (await SharedPreferences.getInstance()).setString(_key, value);

  @override
  Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
    if (_key == 'cycle_data_v2') await p.remove(_legacyKey);
  }

  @override
  Future<String?> readLegacy() async =>
      (await SharedPreferences.getInstance()).getString(_legacyKey);
}

class MemoryStorage implements Storage {
  MemoryStorage([this.value, this.legacy]);
  String? value;
  String? legacy;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async => value = v;

  @override
  Future<void> clear() async {
    value = null;
    legacy = null;
  }

  @override
  Future<String?> readLegacy() async => legacy;
}

/// Decode helper that never throws.
Map<String, dynamic>? tryDecodeMap(String? source) {
  if (source == null) return null;
  try {
    final v = json.decode(source);
    if (v is Map) return Map<String, dynamic>.from(v);
  } catch (_) {}
  return null;
}
