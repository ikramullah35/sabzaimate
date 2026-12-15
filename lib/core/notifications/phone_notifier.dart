import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'notice_planner.dart';

/// Shows scheduled notifications outside the app.
abstract interface class PhoneNotifier {
  /// Whether this device can show them at all.
  bool get supported;

  /// Asks the user for permission. Returns whether it was given.
  Future<bool> requestPermission();

  /// Replaces every waiting notification.
  Future<void> replaceAll(List<PlannedNotice> notices);
}

/// Scheduled by the phone itself, so no server or paid service is involved.
class LocalPhoneNotifier implements PhoneNotifier {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  @override
  bool get supported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _init() => _ready ??= _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
      );

  @override
  Future<bool> requestPermission() async {
    if (!supported) return false;
    await _init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission() ?? false;
    }
    return await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
  }

  @override
  Future<void> replaceAll(List<PlannedNotice> notices) async {
    if (!supported) return;
    await _init();
    await _plugin.cancelAllPendingNotifications();
    for (final n in notices) {
      await _plugin.zonedSchedule(
        id: n.id,
        title: n.title,
        body: n.body,
        // An exact moment, so the phone's time zone database is not needed.
        scheduledDate: tz.TZDateTime.from(n.when, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails('business_reminders', 'Business reminders', styleInformation: BigTextStyleInformation(n.body)),
          iOS: const DarwinNotificationDetails(),
        ),
        // Inexact timing needs no special alarm permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
