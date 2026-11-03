import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Owns the single [FlutterLocalNotificationsPlugin] instance: initialisation,
/// the device's local timezone (needed for "every day at 8:00" reminders),
/// permission prompts, and routing taps/action buttons back into the app.
/// Feature-specific wrappers ([NapNotifications], [ReminderNotifications])
/// build on top of this.
class LocalNotifications {
  LocalNotifications._();
  static final LocalNotifications instance = LocalNotifications._();

  final plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _permissionRequested = false;

  /// Called for every notification tap or action-button press, including the
  /// one that cold-started the app.
  void Function(NotificationResponse response)? onResponse;

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final local = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(local.identifier));
      } catch (e) {
        debugPrint('LocalNotifications: falling back to UTC timezone: $e');
      }
      const androidInit = AndroidInitializationSettings('@drawable/ic_stat_nap');
      // Permissions are asked for on first real use, not at app launch.
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await plugin.initialize(
        settings: const InitializationSettings(android: androidInit, iOS: iosInit),
        onDidReceiveNotificationResponse: (r) => onResponse?.call(r),
      );
      _initialized = true;
    } catch (e) {
      debugPrint('LocalNotifications: init failed: $e');
    }
  }

  /// The tap that launched the app from a terminated state, if any.
  Future<NotificationResponse?> launchResponse() async {
    try {
      final details = await plugin.getNotificationAppLaunchDetails();
      return details?.didNotificationLaunchApp == true ? details!.notificationResponse : null;
    } catch (_) {
      return null;
    }
  }

  /// Asks for notification permission once per app run. Safe to call often.
  Future<void> ensurePermission() async {
    await init();
    if (_permissionRequested) return;
    _permissionRequested = true;
    try {
      await plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('LocalNotifications: permission request failed: $e');
    }
  }

  /// Exact timing when the OS allows it (Android 12+ gates exact alarms
  /// behind SCHEDULE_EXACT_ALARM), otherwise the closest inexact mode.
  Future<AndroidScheduleMode> bestScheduleMode() async {
    final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return AndroidScheduleMode.exactAllowWhileIdle;
    try {
      final canExact = await android.canScheduleExactNotifications() ?? false;
      return canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  /// Whether alarms will fire to-the-minute. Lets the UI explain why a nap
  /// alarm might be a little late and offer to fix it.
  Future<bool> canScheduleExact() async {
    final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;
    try {
      return await android.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system "Alarms & reminders" setting for this app (Android 12+).
  Future<void> requestExactAlarms() async {
    try {
      await plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('LocalNotifications: exact alarm request failed: $e');
    }
  }
}
