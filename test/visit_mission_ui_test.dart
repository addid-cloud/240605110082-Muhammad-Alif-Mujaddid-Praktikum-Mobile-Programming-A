import 'package:flutter/material.dart';
import 'package:flutter_application_1/data/destinations.dart';
import 'package:flutter_application_1/models/travel_memory.dart';
import 'package:flutter_application_1/models/visit.dart';
import 'package:flutter_application_1/screens/visit_mission_page.dart';
import 'package:flutter_application_1/services/visits_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_photo_fixture.dart';

class _MissionService extends VisitsService {
  _MissionService() : super(owner: 'guest');

  VisitMission mission = const VisitMission();

  @override
  Future<VisitMission> loadMission(String destinationId) async => mission;

  @override
  Future<int> totalPoints() async =>
      (mission.checkedIn ? VisitMission.checkInPoints : 0) +
      (mission.photo == null ? 0 : VisitMission.photoPoints);

  @override
  Future<bool> checkIn(String destinationId) async {
    mission = const VisitMission(checkedIn: true);
    return true;
  }

  @override
  Future<bool> completePhotoMission(
    String destinationId,
    MemoryPhoto photo,
  ) async {
    mission = VisitMission(checkedIn: true, photo: photo);
    return true;
  }
}

void main() {
  testWidgets('Misi foto memberi poin setelah foto dikonfirmasi', (
    tester,
  ) async {
    final destination = destinations.first;
    final service = _MissionService();
    final photo = memoryPhotoFixture();

    await tester.pumpWidget(
      MaterialApp(
        home: VisitMissionPage(
          destination: destination,
          service: service,
          takePhoto: () async => photo,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ambil foto misi'), findsNothing);

    await tester.tap(find.text('Saya sudah tiba'));
    await tester.pumpAndSettle();
    expect(find.text('10 poin jelajah'), findsOneWidget);

    final capture = find.text('Ambil foto misi');
    await tester.ensureVisible(capture);
    await tester.tap(capture);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('10 poin jelajah'), findsOneWidget);

    await tester.tap(capture);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Simpan foto'));
    await tester.pumpAndSettle();
    expect(find.text('30 poin jelajah'), findsOneWidget);
    expect(find.text('2 dari 2 misi selesai'), findsOneWidget);
    expect(capture, findsNothing);
  });
}
