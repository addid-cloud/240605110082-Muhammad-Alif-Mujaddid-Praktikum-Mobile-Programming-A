import 'package:flutter/foundation.dart';
import 'package:sembast/sembast.dart';

import '../models/travel_memory.dart';
import 'local_auth.dart';
import 'memories_database_native.dart'
    if (dart.library.js_interop) 'memories_database_web.dart'
    as platform;

class MemoryException implements Exception {
  const MemoryException(this.message);
  final String message;
}

class MemoriesService extends ChangeNotifier {
  MemoriesService({Future<Database> Function()? openDatabase})
    : _openDatabase = openDatabase ?? platform.openMemoriesDatabase;

  static const maxPhotos = 4;
  static const maxPhotoBytes = 2 * 1024 * 1024;
  final Future<Database> Function() _openDatabase;
  final _store = stringMapStoreFactory.store('memories');
  Future<Database>? _opening;
  bool _closed = false;

  Future<Database> _database() async {
    if (_closed) throw StateError('Memories database is closed');
    final current = _opening;
    if (current != null) return current;
    final attempt = _openDatabase();
    _opening = attempt;
    try {
      return await attempt;
    } catch (_) {
      if (identical(_opening, attempt)) _opening = null;
      rethrow;
    }
  }

  Future<List<TravelMemory>> load({String? authorEmail, int limit = 10}) async {
    final db = await _database();
    final records = await _store.find(
      db,
      finder: Finder(
        filter: authorEmail == null
            ? null
            : Filter.equals('authorEmail', authorEmail),
        sortOrders: [SortOrder('createdAt', false)],
        limit: limit,
      ),
    );
    return records
        .map((record) => TravelMemory.fromJson(record.key, record.value))
        .toList();
  }

  static void validatePhoto(MemoryPhoto photo) {
    final bytes = photo.bytes;
    if (bytes.isEmpty || bytes.length > maxPhotoBytes) {
      throw const MemoryException(
        'Ukuran setiap foto maksimal 2 MB. Pilih foto yang lebih kecil.',
      );
    }
    final jpeg =
        bytes.length > 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff;
    final png =
        bytes.length > 8 &&
        listEquals(bytes.take(8).toList(), [137, 80, 78, 71, 13, 10, 26, 10]);
    final webp =
        bytes.length > 12 &&
        String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP';
    if (!jpeg && !png && !webp) {
      throw const MemoryException(
        'Gunakan foto berformat JPG, PNG, atau WebP.',
      );
    }
  }

  Future<String> publish({
    required LocalUser user,
    required List<MemoryPhoto> photos,
    required String destinationName,
    required String region,
    required String caption,
    required DateTime visitedAt,
    String? destinationId,
  }) async {
    destinationName = destinationName.trim();
    region = region.trim();
    caption = caption.trim();
    if (photos.isEmpty || photos.length > maxPhotos) {
      throw const MemoryException('Tambahkan 1–4 foto untuk kenanganmu.');
    }
    for (final photo in photos) {
      validatePhoto(photo);
    }
    if (destinationName.isEmpty ||
        destinationName.length > 120 ||
        region.length > 120 ||
        caption.length > 1000) {
      throw const MemoryException(
        'Isi destinasi dengan benar dan cerita maksimal 1.000 karakter.',
      );
    }
    final date = DateTime(visitedAt.year, visitedAt.month, visitedAt.day);
    final now = DateTime.now();
    if (date.isAfter(DateTime(now.year, now.month, now.day))) {
      throw const MemoryException(
        'Tanggal kunjungan tidak boleh di masa depan.',
      );
    }
    final db = await _database();
    final id = await _store.add(db, {
      'authorEmail': user.email,
      'authorName': user.name,
      'destinationId': destinationId,
      'destinationName': destinationName,
      'region': region,
      'caption': caption,
      'visitedAt':
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      'createdAt': now.toUtc().toIso8601String(),
      'photos': photos.map((photo) => photo.toJson()).toList(),
      'likedBy': <String>[],
    });
    if (!_closed) notifyListeners();
    return id;
  }

  Future<void> toggleLike(String id, LocalUser user) async {
    final db = await _database();
    await db.transaction((transaction) async {
      final record = _store.record(id);
      final value = await record.get(transaction);
      if (value == null) {
        throw const MemoryException('Kenangan ini sudah dihapus.');
      }
      final likes = List<String>.from(value['likedBy'] as List);
      likes.contains(user.email)
          ? likes.remove(user.email)
          : likes.add(user.email);
      await record.update(transaction, {'likedBy': likes});
    });
    if (!_closed) notifyListeners();
  }

  Future<void> delete(String id, LocalUser user) async {
    final db = await _database();
    await db.transaction((transaction) async {
      final record = _store.record(id);
      final value = await record.get(transaction);
      if (value == null || value['authorEmail'] != user.email) {
        throw const MemoryException(
          'Kamu hanya dapat menghapus kenangan sendiri.',
        );
      }
      await record.delete(transaction);
    });
    if (!_closed) notifyListeners();
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    super.dispose();
    final pending = _opening;
    if (pending != null) {
      try {
        await (await pending).close();
      } catch (_) {
        /* Opening failure is shown by the UI. */
      }
    }
  }
}
