import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/travel_memory.dart';
import 'package:flutter_application_1/services/local_auth.dart';
import 'package:flutter_application_1/services/memories_service.dart';
import 'package:sembast/sembast_memory.dart';

import '../support/memory_photo_fixture.dart';

void main() {
  const budi = LocalUser(name: 'Budi', email: 'budi@example.com');
  const sari = LocalUser(name: 'Sari', email: 'sari@example.com');
  late DatabaseFactory factory;
  late MemoriesService service;
  final visited = DateTime(2025, 8, 17);

  setUp(() {
    factory = newDatabaseFactoryMemory();
    service = MemoriesService(
      openDatabase: () => factory.openDatabase('memories.db'),
    );
  });
  tearDown(() async => service.close());

  Future<String> post({
    LocalUser user = budi,
    List<MemoryPhoto>? photos,
    DateTime? date,
  }) => service.publish(
    user: user,
    photos: photos ?? [memoryPhotoFixture()],
    destinationName: ' Raja Ampat ',
    region: ' Papua Barat Daya ',
    caption: ' Senja yang indah. ',
    destinationId: 'raja-ampat',
    visitedAt: date ?? visited,
  );

  test(
    'photo bytes, author, destination and visit date survive reopening',
    () async {
      final id = await post();
      await service.close();
      service = MemoriesService(
        openDatabase: () => factory.openDatabase('memories.db'),
      );
      final memory = (await service.load()).single;
      expect(memory.id, id);
      expect(memory.destinationName, 'Raja Ampat');
      expect(memory.caption, 'Senja yang indah.');
      expect(memory.authorEmail, budi.email);
      expect(memory.destinationId, 'raja-ampat');
      expect(memory.visitedAt, visited);
      expect(memory.photos.single.bytes, memoryPhotoFixture().bytes);
    },
  );

  test('feed is newest first and can be filtered by author', () async {
    final first = await post();
    final second = await post(user: sari);
    expect((await service.load()).map((item) => item.id), [second, first]);
    expect((await service.load(authorEmail: budi.email)).single.id, first);
    expect(await service.load(limit: 1), hasLength(1));
  });

  test('likes toggle per account and survive reload', () async {
    final id = await post();
    await service.toggleLike(id, budi);
    await service.toggleLike(id, sari);
    expect(
      (await service.load()).single.likedBy,
      containsAll([budi.email, sari.email]),
    );
    await service.toggleLike(id, budi);
    expect((await service.load()).single.likedBy, [sari.email]);
  });

  test('only author can delete a memory and its photo data', () async {
    final id = await post();
    await expectLater(
      service.delete(id, sari),
      throwsA(isA<MemoryException>()),
    );
    expect(await service.load(), hasLength(1));
    await service.delete(id, budi);
    expect(await service.load(), isEmpty);
    await expectLater(
      service.toggleLike(id, sari),
      throwsA(isA<MemoryException>()),
    );
  });

  test('empty, excessive, invalid and oversized photos are rejected', () async {
    for (final photos in <List<MemoryPhoto>>[
      [],
      List.filled(5, memoryPhotoFixture()),
      [
        MemoryPhoto(bytes: Uint8List.fromList([1, 2, 3]), name: 'invalid.jpg'),
      ],
      [
        MemoryPhoto(
          bytes: Uint8List(MemoriesService.maxPhotoBytes + 1),
          name: 'large.jpg',
        ),
      ],
    ]) {
      await expectLater(post(photos: photos), throwsA(isA<MemoryException>()));
    }
    expect(await service.load(), isEmpty);
  });

  test('future visits are rejected', () async {
    await expectLater(
      post(date: DateTime.now().add(const Duration(days: 2))),
      throwsA(isA<MemoryException>()),
    );
  });
}
