import 'package:flutter_application_1/data/destinations.dart';
import 'package:flutter_application_1/models/visit.dart';
import 'package:flutter_application_1/services/visit_notifications.dart';
import 'package:flutter_application_1/services/visits_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

import '../support/memory_photo_fixture.dart';

class _Notifications extends VisitNotifications {
  final pending = <int, VisitAlert>{};
  bool allowed = true;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<bool> schedule(VisitSchedule visit) async {
    pending.addEntries(visit.alerts.map((alert) => MapEntry(alert.id, alert)));
    return true;
  }

  @override
  Future<void> cancel(int id) async {
    pending.remove(id * 2);
    pending.remove(id * 2 + 1);
  }
}

void main() {
  final destination = destinations.first;
  late Database db;
  late VisitsService guest;
  late VisitsService member;
  late _Notifications notifications;

  setUp(() async {
    db = await newDatabaseFactoryMemory().openDatabase('visits.db');
    notifications = _Notifications();
    guest = VisitsService(
      owner: 'guest',
      openDatabase: () async => db,
      notifications: notifications,
    );
    member = VisitsService(
      owner: 'member@example.com',
      openDatabase: () async => db,
      notifications: notifications,
    );
  });
  tearDown(() => db.close());

  test(
    'editing replaces both alerts and deleting cancels the remaining alert',
    () async {
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day + 2, 9);
      final original = await guest.saveSchedule(
        destination: destination,
        startsAt: start,
        reminderMinutes: 60,
      );
      expect(original.deviceReminders, isTrue);
      expect(notifications.pending.values.map((alert) => alert.time), [
        start.subtract(const Duration(hours: 1)),
        start,
      ]);
      expect(notifications.pending.values.last.opensMission, isTrue);
      expect(await member.watchSchedules().first, isEmpty);
      await expectLater(
        member.deleteSchedule(original.id),
        throwsA(isA<VisitException>()),
      );

      final updated = await guest.saveSchedule(
        id: original.id,
        destination: destination,
        startsAt: start.add(const Duration(hours: 2)),
        reminderMinutes: 0,
      );
      expect(notifications.pending.values.single.time, updated.startsAt);
      expect((await guest.watchSchedules().first).single.id, original.id);

      await guest.deleteSchedule(original.id);
      expect(notifications.pending, isEmpty);
      expect(await guest.watchSchedules().first, isEmpty);
    },
  );

  test('denied device notifications retain in-app visit alerts', () async {
    notifications.allowed = false;
    final saved = await guest.saveSchedule(
      destination: destination,
      startsAt: DateTime.now().add(const Duration(days: 2)),
      reminderMinutes: 15,
    );
    expect(saved.deviceReminders, isFalse);
    expect(saved.alerts, hasLength(2));
    expect(notifications.pending, isEmpty);
  });

  test(
    'concurrent mission attempts award points once and save the private photo',
    () async {
      final photo = memoryPhotoFixture();
      await expectLater(
        guest.completePhotoMission(destination.id, photo),
        throwsA(isA<VisitException>()),
      );
      expect(
        await Future.wait([
          guest.checkIn(destination.id),
          guest.checkIn(destination.id),
        ]),
        [true, false],
      );
      expect(
        await Future.wait([
          guest.completePhotoMission(destination.id, photo),
          guest.completePhotoMission(destination.id, photo),
        ]),
        [true, false],
      );

      final mission = await guest.loadMission(destination.id);
      expect(mission.checkedIn, isTrue);
      expect(mission.photo?.bytes, photo.bytes);
      expect(await guest.totalPoints(), 30);
      expect(await member.totalPoints(), 0);
      expect((await member.loadMission(destination.id)).photo, isNull);
    },
  );
}
