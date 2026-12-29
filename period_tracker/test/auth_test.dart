import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracker/services/auth_store.dart';
import 'package:period_tracker/services/storage.dart';

void main() {
  test('sign up validates input and signs in', () async {
    final a = AuthStore(storage: MemoryStorage());
    expect(await a.signUp('', 'a@b.co', 'secret1'), isNotNull);
    expect(await a.signUp('Mia', 'nope', 'secret1'), isNotNull);
    expect(await a.signUp('Mia', 'a@b.co', '123'), isNotNull);
    expect(a.ready, isFalse);
    expect(await a.signUp('Mia', 'A@B.co', 'secret1'), isNull);
    expect(a.ready, isTrue);
    expect(a.email, 'a@b.co');
  });

  test('password is not stored in plain text and survives reload', () async {
    final mem = MemoryStorage();
    final a = AuthStore(storage: mem);
    await a.signUp('Mia', 'a@b.co', 'secret1');
    expect(mem.value, isNot(contains('secret1')));

    final b = AuthStore(storage: mem);
    await b.load();
    expect(b.ready, isTrue);
    await b.signOut();
    expect(b.ready, isFalse);

    final c = AuthStore(storage: mem);
    await c.load();
    expect(c.ready, isFalse);
    expect(c.hasAccount, isTrue);
    expect(await c.signIn('a@b.co', 'wrong'), isNotNull);
    expect(c.ready, isFalse);
    expect(await c.signIn(' A@b.co ', 'secret1'), isNull);
    expect(c.ready, isTrue);
  });

  test('guest mode and account erase', () async {
    final a = AuthStore(storage: MemoryStorage());
    await a.continueAsGuest();
    expect(a.ready, isTrue);
    expect(a.isGuest, isTrue);
    await a.signOut();
    expect(a.ready, isFalse);

    await a.signUp('Mia', 'a@b.co', 'secret1');
    await a.deleteAccount();
    expect(a.hasAccount, isFalse);
    expect(a.ready, isFalse);
  });
}
