import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:natal_iq/features/hospitals/models/saved_hospital.dart';

/// Local persistence for the user's saved hospitals, mirroring
/// [ReminderStorage]. Nothing here leaves the device.
class HospitalStorage {
  HospitalStorage._();
  static const _key = 'aanya.hospitals.v1';
  static const _uuid = Uuid();

  /// Parses each record on its own so one corrupt item never wipes the
  /// rest. If anything can't be read, the raw string is copied to
  /// `<key>.corrupt.bak` before any later save can overwrite it.
  static Future<List<SavedHospital>> load() async {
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
    final all = <SavedHospital>[];
    var skipped = false;
    for (final item in parsed) {
      try {
        all.add(SavedHospital.fromJson(Map<String, dynamic>.from(item as Map)));
      } catch (_) {
        skipped = true;
      }
    }
    if (skipped) await _backupCorrupt(prefs, raw);
    all.sort((a, b) => a.isMyUnit == b.isMyUnit ? a.name.compareTo(b.name) : (a.isMyUnit ? -1 : 1));
    return all;
  }

  static Future<void> _backupCorrupt(SharedPreferences prefs, String raw) async {
    try {
      await prefs.setString('$_key.corrupt.bak', raw);
    } catch (_) {}
  }

  static Future<SavedHospital?> myUnit() async {
    for (final h in await load()) {
      if (h.isMyUnit) return h;
    }
    return null;
  }

  static Future<void> _save(List<SavedHospital> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(all.map((e) => e.toJson()).toList()));
  }

  /// Inserts or replaces (by id). Marking one as "my unit" unmarks the rest.
  static Future<void> upsert(SavedHospital hospital) async {
    var all = await load();
    if (hospital.isMyUnit) all = all.map((h) => h.copyWith(isMyUnit: false)).toList();
    final i = all.indexWhere((e) => e.id == hospital.id);
    if (i >= 0) {
      all[i] = hospital;
    } else {
      all.add(hospital);
    }
    await _save(all);
  }

  static Future<void> delete(String id) async {
    final all = await load();
    all.removeWhere((e) => e.id == id);
    await _save(all);
  }

  static String newId() => _uuid.v4();
}
