import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:natal_iq/features/nap/models/nap_session.dart';
import 'package:natal_iq/features/nap/services/nap_notifications.dart';
import 'package:natal_iq/features/nap/services/nap_storage.dart';

/// Tracks the in-progress nap (if any), same `ChangeNotifier` singleton shape
/// as [AuthService]. Persists the running session immediately so an app kill
/// mid-nap doesn't lose it; the alarm itself is scheduled with the OS, so it
/// still fires while the app is closed.
class NapTimerService extends ChangeNotifier {
  NapTimerService._();
  static final NapTimerService instance = NapTimerService._();

  static const _kRunning = 'aanya.nap.running.v2';
  static const _kLegacyRunningStart = 'aanya.nap.running.startMillis.v1';

  NapSession? _running;

  NapSession? get running => _running;
  bool get isRunning => _running != null;
  Duration get elapsed => _running == null ? Duration.zero : DateTime.now().difference(_running!.startTime);

  /// Time left on a countdown nap (never negative), or null if open-ended.
  Duration? get remaining {
    final alarmAt = _running?.alarmAt;
    if (alarmAt == null) return null;
    final left = alarmAt.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kRunning);
    if (raw != null) {
      try {
        _running = NapSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        await prefs.remove(_kRunning);
      }
    } else {
      final legacyStart = prefs.getInt(_kLegacyRunningStart);
      if (legacyStart != null) {
        _running = NapSession(id: NapStorage.newSessionId(), startTime: DateTime.fromMillisecondsSinceEpoch(legacyStart));
        await prefs.remove(_kLegacyRunningStart);
        await prefs.setString(_kRunning, jsonEncode(_running!.toJson()));
      }
    }
    if (_running != null) unawaited(NapNotifications.instance.restoreOngoing(_running!));
  }

  Future<void> start({String? label, Duration? target}) async {
    if (_running != null) return;
    final trimmed = label?.trim();
    _running = NapSession(
      id: NapStorage.newSessionId(),
      startTime: DateTime.now(),
      label: (trimmed?.isEmpty ?? true) ? null : trimmed,
      target: target,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRunning, jsonEncode(_running!.toJson()));
    notifyListeners();
    unawaited(NapNotifications.instance.onNapStarted(_running!));
  }

  Future<void> stop({String? note}) async {
    final running = _running;
    if (running == null) return;
    final finished = running.copyWith(endTime: DateTime.now(), note: note);
    await NapStorage.addSession(finished);
    _running = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kRunning);
    notifyListeners();
    unawaited(NapNotifications.instance.cancelAll());
  }
}
