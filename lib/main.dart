import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:natal_iq/core/services/local_notifications.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/features/auth/services/auth_service.dart';
import 'package:natal_iq/features/more/services/reminder_notifications.dart';
import 'package:natal_iq/features/nap/services/nap_notifications.dart';
import 'package:natal_iq/features/nap/services/nap_timer_service.dart';
import 'package:natal_iq/firebase_options.dart';
import 'package:natal_iq/router/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AuthService.instance.init();
  final notifications = LocalNotifications.instance;
  notifications.onResponse = _handleNotificationResponse;
  await notifications.init();
  await NapTimerService.instance.init();
  final launch = await notifications.launchResponse();
  runApp(const AanyaApp());
  if (launch != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleNotificationResponse(launch));
  }
}

/// Routes a notification tap or action button to the right place: the nap
/// "Stop" button ends the nap, otherwise open the screen it belongs to.
void _handleNotificationResponse(NotificationResponse response) {
  if (response.actionId == NapNotifications.stopActionId) {
    NapTimerService.instance.stop();
  }
  switch (response.payload) {
    case NapNotifications.payload:
      appRouter.push('/nap');
    case ReminderNotifications.payload:
      appRouter.push('/reminders');
  }
}

class AanyaApp extends StatelessWidget {
  const AanyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Aanya — Pregnancy Care Companion',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: appRouter,
    );
  }
}
