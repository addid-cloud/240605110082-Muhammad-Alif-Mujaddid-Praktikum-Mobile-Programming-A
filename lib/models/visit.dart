import 'destination.dart';
import 'travel_memory.dart';

class VisitSchedule {
  const VisitSchedule({
    required this.id,
    required this.destination,
    required this.startsAt,
    required this.reminderMinutes,
    required this.deviceReminders,
  });

  final int id;
  final Destination destination;
  final DateTime startsAt;
  final int? reminderMinutes;
  final bool deviceReminders;

  List<VisitAlert> get alerts {
    final minutes = reminderMinutes;
    if (minutes == null) return const [];
    return [
      if (minutes > 0)
        VisitAlert(
          id: id * 2,
          time: startsAt.subtract(Duration(minutes: minutes)),
          title: 'Pengingat kunjungan',
          message: 'Bersiap untuk berkunjung ke ${destination.name}.',
        ),
      VisitAlert(
        id: id * 2 + 1,
        time: startsAt,
        title: 'Misi di ${destination.name}',
        message: 'Sudah tiba? Check-in dan ambil foto untuk mendapatkan poin.',
        opensMission: true,
      ),
    ];
  }

  factory VisitSchedule.fromJson(int id, Map<String, Object?> json) =>
      VisitSchedule(
        id: id,
        destination: Destination.fromJson(
          Map<String, Object?>.from(json['destination'] as Map),
        ),
        startsAt: DateTime.fromMillisecondsSinceEpoch(json['startsAt'] as int),
        reminderMinutes: json['reminderMinutes'] as int?,
        deviceReminders: json['deviceReminders'] as bool,
      );
}

class VisitAlert {
  const VisitAlert({
    required this.id,
    required this.time,
    required this.title,
    required this.message,
    this.opensMission = false,
  });

  final int id;
  final DateTime time;
  final String title;
  final String message;
  final bool opensMission;
}

class VisitMission {
  const VisitMission({this.checkedIn = false, this.photo});

  static const checkInPoints = 10;
  static const photoPoints = 20;
  final bool checkedIn;
  final MemoryPhoto? photo;
}
