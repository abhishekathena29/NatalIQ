import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:natal_iq/features/nap/models/nap_session.dart';

/// Local persistence for finished nap sessions, mirroring [JournalStorage]'s
/// shared_preferences-backed list store. The in-progress session (if any)
/// lives separately in [NapTimerService], not here.
class NapStorage {
  NapStorage._();
  static const _key = 'aanya.nap.sessions.v1';
  static const _uuid = Uuid();

  /// Parses each record on its own so one corrupt item never wipes the
  /// rest. If anything can't be read, the raw string is copied to
  /// `<key>.corrupt.bak` before any later save can overwrite it.
  static Future<List<NapSession>> loadSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } catch (_) {
      parsed = null;
    }
    if (parsed is! List) {
      await _backupCorrupt(prefs, raw);
      return [];
    }
    final sessions = <NapSession>[];
    var skipped = false;
    for (final item in parsed) {
      try {
        sessions.add(NapSession.fromJson(Map<String, dynamic>.from(item as Map)));
      } catch (_) {
        skipped = true;
      }
    }
    if (skipped) await _backupCorrupt(prefs, raw);
    sessions.sort((a, b) => b.startTime.compareTo(a.startTime));
    return sessions;
  }

  static Future<void> _backupCorrupt(SharedPreferences prefs, String raw) async {
    try {
      await prefs.setString('$_key.corrupt.bak', raw);
    } catch (_) {}
  }

  static Future<void> _saveSessions(List<NapSession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(sessions.map((e) => e.toJson()).toList()));
  }

  static Future<void> addSession(NapSession session) async {
    final all = await loadSessions();
    all.insert(0, session);
    await _saveSessions(all);
  }

  static Future<void> deleteSession(String id) async {
    final all = await loadSessions();
    all.removeWhere((e) => e.id == id);
    await _saveSessions(all);
  }

  static String newSessionId() => _uuid.v4();
}
