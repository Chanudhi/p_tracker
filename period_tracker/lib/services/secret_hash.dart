import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Salted, repeatedly hashed digest used for passwords and PINs. Neither is
/// ever stored; only this digest is.
String hashSecret(String secret, String salt) {
  var bytes = Uint8List.fromList(utf8.encode('$salt:$secret'));
  for (var i = 0; i < 20000; i++) {
    bytes = Uint8List.fromList(sha256.convert(bytes).bytes);
  }
  return base64.encode(bytes);
}

String newSalt() {
  final r = Random.secure();
  return base64.encode(List<int>.generate(16, (_) => r.nextInt(256)));
}
