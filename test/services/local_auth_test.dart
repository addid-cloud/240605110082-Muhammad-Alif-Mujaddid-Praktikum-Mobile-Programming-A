import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/services/local_auth.dart';

import '../support/memory_store.dart';

void main() {
  late MemoryStore store;
  late LocalAuth auth;

  setUp(() {
    store = MemoryStore();
    auth = LocalAuth(store: store, iterations: 10);
  });

  test(
    'registration persists session, hashes password and normalizes email',
    () async {
      final user = await auth.register(
        ' Budi ',
        ' BUDI@EXAMPLE.COM ',
        'password123',
      );
      expect(user.name, 'Budi');
      expect(user.email, 'budi@example.com');
      expect(store.values.values.join(), isNot(contains('password123')));
      final restored = await LocalAuth(store: store).restoreSession();
      expect(restored?.email, user.email);
      await auth.logout();
      expect(await auth.restoreSession(), isNull);
      expect(
        (await auth.login('BUDI@example.com', 'password123')).name,
        'Budi',
      );
    },
  );

  test(
    'duplicate email, wrong password and unknown account are rejected',
    () async {
      await auth.register('Budi', 'budi@example.com', 'password123');
      await expectLater(
        auth.register('Other', 'BUDI@example.com', 'otherpass'),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        auth.login('budi@example.com', 'wrongpass'),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        auth.login('missing@example.com', 'password123'),
        throwsA(isA<AuthException>()),
      );
    },
  );

  test('registration rejects invalid identity and short password', () async {
    await expectLater(
      auth.register('Budi', 'invalid', 'password123'),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      auth.register('Budi', 'budi@example.com', '123'),
      throwsA(isA<AuthException>()),
    );
  });
}
