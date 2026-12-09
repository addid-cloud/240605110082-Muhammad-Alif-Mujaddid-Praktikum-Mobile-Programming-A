import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/screens/create_memory_page.dart';
import 'package:flutter_application_1/screens/memories_feed_tab.dart';
import 'package:flutter_application_1/services/local_auth.dart';
import 'package:flutter_application_1/services/memories_service.dart';
import 'package:sembast/sembast_memory.dart';

import 'support/memory_photo_fixture.dart';

void main() {
  const user = LocalUser(name: 'Budi', email: 'budi@example.com');
  late MemoriesService service;
  setUp(() {
    final factory = newDatabaseFactoryMemory();
    service = MemoriesService(
      openDatabase: () => factory.openDatabase('ui.db'),
    );
  });
  tearDown(() => service.close());

  testWidgets('user picks a photo, publishes a story and sees it in the feed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => CreateMemoryPage(
                      user: user,
                      service: service,
                      photoPicker: (_) async => [memoryPhotoFixture()],
                    ),
                  ),
                ),
                child: const Text('Buat'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih foto kenangan'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hapus foto 1'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('memory-destination')),
      'Raja Ampat',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('memory-caption')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.byKey(const Key('memory-caption')),
      'Liburan yang tak terlupakan.',
    );
    await tester.ensureVisible(find.text('Bagikan ke feed'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Bagikan ke feed'));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pumpAndSettle();
    expect(find.text('Buat'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemoriesFeedTab(
            service: service,
            user: user,
            onCreate: () {},
            onLogin: () {},
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Liburan yang tak terlupakan.'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Raja Ampat'), findsOneWidget);
    expect(find.text('Liburan yang tak terlupakan.'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Sukai kenangan'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Sukai kenangan'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('1 suka'), findsOneWidget);
  });

  testWidgets('guest can read feed and is directed to login to create', (
    tester,
  ) async {
    var login = false;
    await tester.runAsync(() => service.load());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemoriesFeedTab(
            service: service,
            user: null,
            onCreate: () => fail('Guest cannot compose'),
            onLogin: () => login = true,
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bagikan kenangan'));
    expect(login, isTrue);
  });

  testWidgets('failed save preserves selected photo and story for retry', (
    tester,
  ) async {
    final failing = MemoriesService(
      openDatabase: () async => throw StateError('Storage unavailable'),
    );
    addTearDown(failing.close);
    await tester.pumpWidget(
      MaterialApp(
        home: CreateMemoryPage(
          user: user,
          service: failing,
          photoPicker: (_) async => [memoryPhotoFixture()],
        ),
      ),
    );
    await tester.tap(find.text('Pilih foto kenangan'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('memory-destination')),
      'Bromo',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('memory-caption')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.byKey(const Key('memory-caption')),
      'Cerita tetap ada.',
    );
    await tester.ensureVisible(find.text('Bagikan ke feed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bagikan ke feed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kenangan belum tersimpan.'), findsOneWidget);
    expect(find.text('Cerita tetap ada.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byTooltip('Hapus foto 1'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byTooltip('Hapus foto 1'), findsOneWidget);
  });
}
