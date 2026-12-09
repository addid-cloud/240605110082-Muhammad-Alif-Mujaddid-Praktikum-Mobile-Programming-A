import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/visit.dart';

class VisitNotifications {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<bool?>? _initializing;

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<bool?> _initialize() async {
    try {
      return await (_initializing ??= _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('ic_visit_notification'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      ));
    } catch (_) {
      _initializing = null;
      rethrow;
    }
  }

  Future<bool> requestPermission() async {
    if (!supported) return false;
    try {
      if (await _initialize() != true) return false;
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(alert: true, sound: true) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> schedule(VisitSchedule visit) async {
    try {
      if (await _initialize() != true) return false;
      for (final alert in visit.alerts) {
        if (!alert.time.isAfter(DateTime.now())) continue;
        await _plugin.zonedSchedule(
          alert.id,
          alert.title,
          alert.message,
          tz.TZDateTime.from(alert.time, tz.UTC),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'visit_reminders',
              'Jadwal dan misi wisata',
              channelDescription: 'Pengingat jadwal kunjungan dan misi wisata.',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(presentBadge: false),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
      return true;
    } catch (_) {
      await cancel(visit.id);
      return false;
    }
  }

  Future<void> cancel(int id) async {
    if (!supported) return;
    if (await _initialize() != true) {
      throw StateError('Notifikasi perangkat belum siap.');
    }
    await _plugin.cancel(id * 2);
    await _plugin.cancel(id * 2 + 1);
  }
}
