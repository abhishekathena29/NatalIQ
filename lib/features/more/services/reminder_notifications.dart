import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:natal_iq/core/services/local_notifications.dart';
import 'package:natal_iq/features/more/models/reminder.dart';

/// Schedules each enabled [Reminder] as a notification that repeats every
/// day at its time of day.
class ReminderNotifications {
  ReminderNotifications._();
  static final ReminderNotifications instance = ReminderNotifications._();

  /// Payload on every reminder notification — tapping one opens Reminders.
  static const payload = 'reminder';

  /// Cancels any previous schedule for [reminder], then schedules it again
  /// if enabled. Returns false when the reminder is enabled but couldn't be
  /// scheduled because notifications aren't allowed (or scheduling failed).
  /// Pass [askPermission] when the user just turned the reminder on, so the
  /// system prompt is shown again if needed. Never throws.
  Future<bool> sync(Reminder reminder, {bool askPermission = false}) async {
    await cancel(reminder);
    if (!reminder.enabled) return true;
    try {
      final allowed = await LocalNotifications.instance.ensurePermission(force: askPermission);
      if (!allowed) return false;
      final now = tz.TZDateTime.now(tz.local);
      var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, reminder.time.hour, reminder.time.minute);
      if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
      await LocalNotifications.instance.plugin.zonedSchedule(
        id: reminder.notificationId,
        title: reminder.label,
        body: 'A gentle nudge from Natal IQ.',
        payload: payload,
        scheduledDate: next,
        matchDateTimeComponents: DateTimeComponents.time,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminders',
            'Reminders',
            channelDescription: 'Your daily reminders, like vitamins or water',
            icon: 'ic_stat_nap',
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
          ),
          iOS: DarwinNotificationDetails(presentAlert: true, presentBanner: true, presentSound: true),
        ),
        androidScheduleMode: await LocalNotifications.instance.bestScheduleMode(),
      );
      return true;
    } catch (e) {
      debugPrint('ReminderNotifications: could not schedule ${reminder.id}: $e');
      return false;
    }
  }

  Future<void> cancel(Reminder reminder) async {
    try {
      await LocalNotifications.instance.init();
      await LocalNotifications.instance.plugin.cancel(id: reminder.notificationId);
    } catch (e) {
      debugPrint('ReminderNotifications: could not cancel ${reminder.id}: $e');
    }
  }
}
