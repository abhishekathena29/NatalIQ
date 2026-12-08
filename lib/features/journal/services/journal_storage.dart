import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:natal_iq/features/journal/models/journal_entry.dart';

/// Local persistence for journal entries, mirroring [ChatStorage]'s
/// shared_preferences-backed list store.
class JournalStorage {
  JournalStorage._();
  static const _key = 'aanya.journal.entries.v1';
  static const _uuid = Uuid();

  /// Parses each record on its own so one corrupt item never wipes the
  /// rest. If anything can't be read, the raw string is copied to
  /// `<key>.corrupt.bak` before any later save can overwrite it.
  static Future<List<JournalEntry>> loadEntries() async {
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
    final entries = <JournalEntry>[];
    var skipped = false;
    for (final item in parsed) {
      try {
        entries.add(JournalEntry.fromJson(Map<String, dynamic>.from(item as Map)));
      } catch (_) {
        skipped = true;
      }
    }
    if (skipped) await _backupCorrupt(prefs, raw);
    entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return entries;
  }

  static Future<void> _backupCorrupt(SharedPreferences prefs, String raw) async {
    try {
      await prefs.setString('$_key.corrupt.bak', raw);
    } catch (_) {}
  }

  static Future<void> _saveEntries(List<JournalEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(entries.map((e) => e.toJson()).toList()));
  }

  static Future<void> upsertEntry(JournalEntry entry) async {
    final all = await loadEntries();
    final idx = all.indexWhere((e) => e.id == entry.id);
    if (idx >= 0) {
      all[idx] = entry;
    } else {
      all.insert(0, entry);
    }
    await _saveEntries(all);
  }

  static Future<JournalEntry?> getEntry(String id) async {
    final all = await loadEntries();
    for (final e in all) {
      if (e.id == id) return e;
    }
    return null;
  }

  static Future<void> deleteEntry(String id) async {
    final all = await loadEntries();
    all.removeWhere((e) => e.id == id);
    await _saveEntries(all);
  }

  static String newEntryId() => _uuid.v4();
}
