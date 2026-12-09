import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/services/destination_comments.dart';
import 'package:flutter_application_1/services/local_auth.dart';

import '../support/memory_store.dart';

const budi = LocalUser(name: 'Budi', email: 'budi@example.com');
const sari = LocalUser(name: 'Sari', email: 'sari@example.com');

void main() {
  test(
    'comments persist per destination with author and creation time',
    () async {
      final store = MemoryStore();
      final service = DestinationComments(store);
      await service.add(
        'bromo',
        budi,
        '  Datang pagi untuk menikmati sunrise.  ',
      );
      final comments = await DestinationComments(store).load('bromo');
      expect(comments.single.text, 'Datang pagi untuk menikmati sunrise.');
      expect(comments.single.authorName, 'Budi');
      expect(comments.single.createdAt.isUtc, isTrue);
      expect(await service.load('ubud'), isEmpty);
      final updated = await service.add('bromo', sari, 'Pemandangannya indah!');
      expect(updated.first.authorName, 'Sari');
      expect(updated.map((comment) => comment.id).toSet().length, 2);
    },
  );

  test('only the author can delete their comment', () async {
    final service = DestinationComments(MemoryStore());
    final comment = (await service.add('bromo', budi, 'Bagus!')).single;
    await expectLater(
      service.delete('bromo', sari, comment.id),
      throwsA(isA<CommentException>()),
    );
    expect((await service.load('bromo')).length, 1);
    await service.delete('bromo', budi, comment.id);
    expect(await service.load('bromo'), isEmpty);
  });

  test(
    'blank and oversized comments are rejected without writing data',
    () async {
      final store = MemoryStore();
      final service = DestinationComments(store);
      for (final text in ['   ', 'a' * 501]) {
        await expectLater(
          service.add('bromo', budi, text),
          throwsA(isA<CommentException>()),
        );
      }
      expect(store.values, isEmpty);
    },
  );
}
