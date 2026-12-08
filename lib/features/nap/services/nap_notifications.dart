import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:natal_iq/core/services/local_notifications.dart';
import 'package:natal_iq/features/nap/models/nap_session.dart';

/// Nap-specific notifications on top of [LocalNotifications]:
///  - an ongoing "Napping" notification with a live timer and a Stop button,
///    so the nap can be controlled without reopening the app;
///  - a wake-up alarm (sound + vibration, repeating until dismissed) when a
///    countdown nap reaches zero;
///  - a gentle "Still napping?" check-in for open-ended naps that run long.
class NapNotifications {
  NapNotifications._();
  static final NapNotifications instance = NapNotifications._();

  /// Payload on every nap notification — tapping one opens the nap screen.
  static const payload = 'nap';

  /// Action id of the "Stop nap" / "I'm awake" buttons.
  static const stopActionId = 'nap_stop';

  static const _reminderId = 9001;
  static const _alarmId = 9002;
  static const _ongoingId = 9003;
  static const _reminderDelay = Duration(hours: 2);

  /// Android FLAG_INSISTENT: the alarm sound repeats until the user responds.
  static const _flagInsistent = 4;

  static const _stopAction = AndroidNotificationAction(
    stopActionId,
    'Stop nap',
    showsUserInterface: true,
    cancelNotification: true,
  );

  FlutterLocalNotificationsPlugin get _plugin => LocalNotifications.instance.plugin;

  /// Shows the ongoing notification and schedules the alarm or check-in.
  /// Never throws — a notification problem must not break starting a nap.
  Future<void> onNapStarted(NapSession nap) async {
    try {
      await LocalNotifications.instance.ensurePermission();
      await _showOngoing(nap);
      final alarmAt = nap.alarmAt;
      if (alarmAt != null) {
        await _scheduleAlarm(nap, alarmAt);
      } else {
        await _scheduleStillNapping(nap.startTime);
      }
    } catch (e) {
      debugPrint('NapNotifications: could not set up nap notifications: $e');
    }
  }

  /// Re-posts the ongoing notification after an app restart mid-nap, in case
  /// the system cleared it, and re-schedules the wake-up alarm / check-in
  /// (same ids, so this replaces rather than duplicates). If the alarm time
  /// has already passed, the OS alarm has fired (or was missed); we don't
  /// ring again on launch — the ongoing notification and the nap screen show
  /// "Time's up" until the user stops the nap.
  Future<void> restoreOngoing(NapSession nap) async {
    try {
      await LocalNotifications.instance.init();
      await _showOngoing(nap);
      await reschedule(nap);
    } catch (e) {
      debugPrint('NapNotifications: could not restore ongoing notification: $e');
    }
  }

  /// Re-schedules the alarm (or "still napping" check-in) for a running nap,
  /// e.g. after exact-alarm permission is granted so it becomes exact.
  /// Times already in the past are skipped. Never throws.
  Future<void> reschedule(NapSession nap) async {
    try {
      await LocalNotifications.instance.init();
      final alarmAt = nap.alarmAt;
      if (alarmAt != null) {
        await _scheduleAlarm(nap, alarmAt);
      } else {
        await _scheduleStillNapping(nap.startTime);
      }
    } catch (e) {
      debugPrint('NapNotifications: could not reschedule nap alarm: $e');
    }
  }

  Future<void> cancelAll() async {
    try {
      await LocalNotifications.instance.init();
      await _plugin.cancel(id: _reminderId);
      await _plugin.cancel(id: _alarmId);
      await _plugin.cancel(id: _ongoingId);
    } catch (e) {
      debugPrint('NapNotifications: could not cancel nap notifications: $e');
    }
  }

  Future<void> _showOngoing(NapSession nap) async {
    // iOS has no ongoing notifications; the scheduled alarm covers it there.
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final alarmAt = nap.alarmAt;
    final countdown = alarmAt != null && alarmAt.isAfter(DateTime.now());
    await _plugin.show(
      id: _ongoingId,
      title: countdown ? '${nap.displayName} · wake-up alarm set' : '${nap.displayName} in progress',
      body: countdown ? 'Rest well — we\'ll wake you when the timer ends.' : 'Tap to open the nap timer.',
      payload: payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'nap_ongoing',
          'Nap in progress',
          channelDescription: 'Shows a running nap with a Stop button',
          icon: 'ic_stat_nap',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          onlyAlertOnce: true,
          showWhen: true,
          usesChronometer: true,
          chronometerCountDown: countdown,
          when: (countdown ? alarmAt : nap.startTime).millisecondsSinceEpoch,
          category: AndroidNotificationCategory.stopwatch,
          actions: const [_stopAction],
        ),
      ),
    );
  }

  Future<void> _scheduleAlarm(NapSession nap, DateTime alarmAt) async {
    final fireAt = tz.TZDateTime.from(alarmAt, tz.local);
    if (fireAt.isBefore(tz.TZDateTime.now(tz.local))) return;
    await _plugin.zonedSchedule(
      id: _alarmId,
      title: 'Time to wake up',
      body: 'Your ${nap.displayName.toLowerCase()} timer has finished.',
      payload: payload,
      scheduledDate: fireAt,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'nap_alarm',
          'Nap alarm',
          channelDescription: 'Wake-up alarm when a nap timer reaches zero',
          icon: 'ic_stat_nap',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 800, 400, 800, 400, 800]),
          additionalFlags: Int32List.fromList([_flagInsistent]),
          visibility: NotificationVisibility.public,
          actions: const [
            AndroidNotificationAction(stopActionId, "I'm awake", showsUserInterface: true, cancelNotification: true),
          ],
        ),
        iOS: const DarwinNotificationDetails(presentAlert: true, presentBanner: true, presentSound: true),
      ),
      androidScheduleMode: await LocalNotifications.instance.bestScheduleMode(),
    );
  }

  Future<void> _scheduleStillNapping(DateTime startedAt) async {
    final fireAt = tz.TZDateTime.from(startedAt.add(_reminderDelay), tz.local);
    if (fireAt.isBefore(tz.TZDateTime.now(tz.local))) return;
    await _plugin.zonedSchedule(
      id: _reminderId,
      title: 'Still napping?',
      body: "It's been a couple of hours — just checking in on your nap.",
      payload: payload,
      scheduledDate: fireAt,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'nap_reminders',
          'Nap reminders',
          channelDescription: 'A gentle check-in when a nap has run long',
          icon: 'ic_stat_nap',
          actions: [_stopAction],
        ),
        iOS: DarwinNotificationDetails(),
      ),
      // Inexact: a check-in ~2h later doesn't need to be to-the-second.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
