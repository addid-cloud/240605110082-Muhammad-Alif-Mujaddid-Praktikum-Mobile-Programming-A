import 'dart:convert';

import 'package:sembast/sembast.dart';

import '../models/destination.dart';
import '../models/travel_memory.dart';
import '../models/visit.dart';
import 'memories_database_native.dart'
    if (dart.library.js_interop) 'memories_database_web.dart'
    as platform;
import 'memories_service.dart';
import 'visit_notifications.dart';

class VisitException implements Exception {
  const VisitException(this.message);

  final String message;
}

class VisitsService {
  VisitsService({
    required this.owner,
    VisitNotifications? notifications,
    Future<Database> Function()? openDatabase,
  }) : notifications = notifications ?? VisitNotifications(),
       _openDatabase =
           openDatabase ??
           (() => platform.openLocalDatabase('jelajah_visits_v1'));

  final String owner;
  final VisitNotifications notifications;
  final Future<Database> Function() _openDatabase;
  final _schedules = intMapStoreFactory.store('schedules');
  final _missions = stringMapStoreFactory.store('missions');
  final _photos = stringMapStoreFactory.store('mission_photos');
  Future<Database>? _opening;

  Future<Database> _database() async {
    final opening = _opening ??= _openDatabase();
    try {
      return await opening;
    } catch (_) {
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  Stream<List<VisitSchedule>> watchSchedules() async* {
    final db = await _database();
    yield* _schedules
        .query(
          finder: Finder(
            filter: Filter.equals('owner', owner),
            sortOrders: [SortOrder('startsAt')],
          ),
        )
        .onSnapshots(db)
        .map(
          (records) => [
            for (final record in records)
              VisitSchedule.fromJson(record.key, record.value),
          ],
        );
  }

  Future<VisitSchedule> saveSchedule({
    int? id,
    required Destination destination,
    required DateTime startsAt,
    required int? reminderMinutes,
  }) async {
    if (!startsAt.isAfter(DateTime.now())) {
      throw const VisitException('Pilih tanggal dan jam yang akan datang.');
    }
    final db = await _database();
    final allowDevice =
        reminderMinutes != null && await notifications.requestPermission();

    VisitSchedule? previous;
    VisitSchedule? scheduled;
    try {
      return await db.transaction((transaction) async {
        if (id != null) previous = await _readSchedule(transaction, id);
        if (!startsAt.isAfter(DateTime.now())) {
          throw const VisitException('Pilih tanggal dan jam yang akan datang.');
        }
        final data = <String, Object?>{
          'owner': owner,
          'destination': destination.toJson(),
          'startsAt': startsAt.millisecondsSinceEpoch,
          'reminderMinutes': reminderMinutes,
          'deviceReminders': false,
        };
        final key = id ?? await _schedules.add(transaction, data);
        final visit = VisitSchedule.fromJson(key, data);
        if (previous?.deviceReminders == true) {
          await notifications.cancel(key);
        }
        if (allowDevice && await notifications.schedule(visit)) {
          scheduled = visit;
          data['deviceReminders'] = true;
        }
        await _schedules.record(key).put(transaction, data);
        return VisitSchedule.fromJson(key, data);
      });
    } catch (_) {
      if (scheduled case final visit?) await notifications.cancel(visit.id);
      if (previous case final visit? when visit.deviceReminders) {
        await notifications.schedule(visit);
      }
      rethrow;
    }
  }

  Future<VisitSchedule> _readSchedule(DatabaseClient db, int id) async {
    final data = await _schedules.record(id).get(db);
    if (data == null || data['owner'] != owner) {
      throw const VisitException('Jadwal ini sudah tidak tersedia.');
    }
    return VisitSchedule.fromJson(id, data);
  }

  Future<void> deleteSchedule(int id) async {
    final db = await _database();
    VisitSchedule? previous;
    try {
      await db.transaction((transaction) async {
        previous = await _readSchedule(transaction, id);
        if (previous!.deviceReminders) await notifications.cancel(id);
        await _schedules.record(id).delete(transaction);
      });
    } catch (_) {
      if (previous case final visit? when visit.deviceReminders) {
        await notifications.schedule(visit);
      }
      rethrow;
    }
  }

  String _missionKey(String destinationId) =>
      jsonEncode([owner, destinationId]);

  Future<VisitMission> loadMission(String destinationId) async {
    final key = _missionKey(destinationId);
    final db = await _database();
    return db.transaction((transaction) async {
      final mission = await _missions.record(key).get(transaction);
      if (mission == null) return const VisitMission();
      final photo = await _photos.record(key).get(transaction);
      return VisitMission(
        checkedIn: true,
        photo: photo == null ? null : MemoryPhoto.fromJson(photo),
      );
    });
  }

  Future<int> totalPoints() async {
    final db = await _database();
    final missions = await _missions.find(
      db,
      finder: Finder(filter: Filter.equals('owner', owner)),
    );
    return missions.fold<int>(
      0,
      (total, entry) => total + (entry.value['points'] as int),
    );
  }

  Future<bool> checkIn(String destinationId) async {
    final record = _missions.record(_missionKey(destinationId));
    final db = await _database();
    return db.transaction((transaction) async {
      if (await record.exists(transaction)) return false;
      await record.put(transaction, {
        'owner': owner,
        'points': VisitMission.checkInPoints,
      });
      return true;
    });
  }

  Future<bool> completePhotoMission(
    String destinationId,
    MemoryPhoto photo,
  ) async {
    MemoriesService.validatePhoto(photo);
    final key = _missionKey(destinationId);
    final db = await _database();
    return db.transaction((transaction) async {
      final mission = _missions.record(key);
      if (!await mission.exists(transaction)) {
        throw const VisitException('Check-in dulu untuk membuka misi foto.');
      }
      final proof = _photos.record(key);
      if (await proof.exists(transaction)) return false;
      await proof.put(transaction, photo.toJson());
      await mission.update(transaction, {
        'points': VisitMission.checkInPoints + VisitMission.photoPoints,
      });
      return true;
    });
  }

  Future<void> close() async {
    final opening = _opening;
    if (opening == null) return;
    try {
      await (await opening).close();
    } catch (_) {
      // Read and write errors are handled by the visit screens.
    }
  }
}
