import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:natal_iq/features/more/models/reminder.dart';

/// Local persistence for reminders, mirroring [NapStorage]'s
/// shared_preferences-backed list store.
class ReminderStorage {
  ReminderStorage._();
  static const _key = 'aanya.reminders.v1';
  static const _uuid = Uuid();
  static final _random = Random();

  static Future<List<Reminder>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final parsed = jsonDecode(raw) as List;
      final reminders = parsed.map((e) => Reminder.fromJson(e as Map<String, dynamic>)).toList();
      reminders.sort((a, b) => (a.time.hour * 60 + a.time.minute).compareTo(b.time.hour * 60 + b.time.minute));
      return reminders;
    } catch (_) {
      return [];
    }
  }

  static Future<void> _save(List<Reminder> reminders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(reminders.map((e) => e.toJson()).toList()));
  }

  /// Inserts or replaces (by id).
  static Future<void> upsert(Reminder reminder) async {
    final all = await load();
    final i = all.indexWhere((e) => e.id == reminder.id);
    if (i >= 0) {
      all[i] = reminder;
    } else {
      all.add(reminder);
    }
    await _save(all);
  }

  static Future<void> delete(String id) async {
    final all = await load();
    all.removeWhere((e) => e.id == id);
    await _save(all);
  }

  static String newId() => _uuid.v4();

  /// Kept clear of the nap notification ids (9001–9003).
  static int newNotificationId() => 100000 + _random.nextInt(1 << 30);
}
