import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/screens/auth_page.dart';
import 'package:flutter_application_1/services/local_auth.dart';

import 'support/memory_store.dart';

void main() {
  testWidgets('registration validates fields and creates a local account', (
    tester,
  ) async {
    final auth = LocalAuth(store: MemoryStore(), iterations: 10);
    LocalUser? signedIn;
    await tester.pumpWidget(
      MaterialApp(
        home: AuthPage(
          auth: auth,
          onAuthenticated: (user) => signedIn = user,
          onGuest: () {},
        ),
      ),
    );
    final switchButton = find.text('Belum punya akun? Daftar');
    await tester.ensureVisible(switchButton);
    await tester.pumpAndSettle();
    await tester.tap(switchButton);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Nama minimal 2 karakter.'), findsOneWidget);
    expect(find.text('Masukkan email yang valid.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Budi');
    await tester.enterText(fields.at(1), 'budi@example.com');
    await tester.enterText(fields.at(2), 'password123');
    await tester.enterText(fields.at(3), 'different');
    await tester.ensureVisible(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi tidak sama.'), findsOneWidget);

    await tester.enterText(fields.at(3), 'password123');
    await tester.ensureVisible(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Daftar sekarang'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(signedIn?.email, 'budi@example.com');
  });

  testWidgets(
    'login displays wrong password and accepts registered credentials',
    (tester) async {
      final auth = LocalAuth(store: MemoryStore(), iterations: 10);
      await tester.runAsync(
        () => auth.register('Budi', 'budi@example.com', 'password123'),
      );
      LocalUser? signedIn;
      await tester.pumpWidget(
        MaterialApp(
          home: AuthPage(
            auth: auth,
            onAuthenticated: (user) => signedIn = user,
            onGuest: () {},
          ),
        ),
      );
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'budi@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
      await tester.ensureVisible(find.text('Masuk'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Masuk'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
      expect(signedIn, isNull);
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.ensureVisible(find.text('Masuk'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Masuk'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      expect(signedIn?.name, 'Budi');
    },
  );
}
