import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/screens/destination_comments_section.dart';
import 'package:flutter_application_1/services/destination_comments.dart';
import 'package:flutter_application_1/services/local_auth.dart';

import 'support/memory_store.dart';

void main() {
  const user = LocalUser(name: 'Budi', email: 'budi@example.com');

  testWidgets('signed in user can post, reopen, and delete a comment', (
    tester,
  ) async {
    final service = DestinationComments(MemoryStore());
    Widget page() => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: DestinationCommentsSection(
              destinationId: 'bromo',
              comments: service,
              user: user,
              onLogin: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim komentar'));
    await tester.pumpAndSettle();
    expect(find.text('Komentar tidak boleh kosong.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('comment-input')),
      'Tempatnya indah sekali.',
    );
    await tester.ensureVisible(find.text('Kirim komentar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim komentar'));
    await tester.pumpAndSettle();
    expect(find.text('Komentar (1)'), findsOneWidget);
    expect(find.text('Tempatnya indah sekali.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(find.text('Tempatnya indah sekali.'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Hapus komentar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus komentar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Komentar (0)'), findsOneWidget);
    expect(await service.load('bromo'), isEmpty);
  });

  testWidgets(
    'guest sees comments and login action, no composer or delete button',
    (tester) async {
      final service = DestinationComments(MemoryStore());
      await service.add('bromo', user, 'Tips perjalanan.');
      var loginRequested = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DestinationCommentsSection(
                destinationId: 'bromo',
                comments: service,
                user: null,
                onLogin: () => loginRequested = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tips perjalanan.'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.byTooltip('Hapus komentar'), findsNothing);
      await tester.tap(find.text('Masuk untuk berkomentar'));
      expect(loginRequested, isTrue);
    },
  );
}
