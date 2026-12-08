import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:natal_iq/features/chat/models/chat_message.dart';

/// Local persistence for chat threads, mirroring `src/lib/chat-storage.ts`'s
/// localStorage-backed thread store.
class ChatStorage {
  ChatStorage._();
  static const _key = 'aanya.chat.threads.v1';
  static const _uuid = Uuid();
  static const defaultTitle = 'New conversation';

  /// All saved threads, newest first. Malformed entries are skipped rather
  /// than discarding everything. Throws if storage itself can't be read.
  static Future<List<ChatThread>> loadThreads() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    List<dynamic> parsed;
    try {
      parsed = jsonDecode(raw) as List;
    } catch (e) {
      debugPrint('ChatStorage: unreadable thread store: $e');
      return [];
    }
    final threads = <ChatThread>[];
    for (final t in parsed) {
      try {
        threads.add(ChatThread.fromJson(t as Map<String, dynamic>));
      } catch (e) {
        debugPrint('ChatStorage: skipping malformed thread: $e');
      }
    }
    threads.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return threads;
  }

  static Future<void> _saveThreads(List<ChatThread> threads) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(threads.map((t) => t.toJson()).toList()));
  }

  static Future<void> upsertThread(ChatThread thread) async {
    final all = await loadThreads();
    final idx = all.indexWhere((t) => t.id == thread.id);
    if (idx >= 0) {
      all[idx] = thread;
    } else {
      all.insert(0, thread);
    }
    await _saveThreads(all);
  }

  static Future<ChatThread?> getThread(String id) async {
    final all = await loadThreads();
    for (final t in all) {
      if (t.id == id) return t;
    }
    return null;
  }

  static Future<void> deleteThread(String id) async {
    final all = await loadThreads();
    all.removeWhere((t) => t.id == id);
    await _saveThreads(all);
  }

  /// Threads that have at least one message, newest first. Empty threads
  /// (left over from older versions that saved a thread before the first
  /// message) are removed from storage.
  static Future<List<ChatThread>> loadNonEmptyThreads() async {
    final all = await loadThreads();
    final nonEmpty = all.where((t) => t.messages.isNotEmpty).toList();
    if (nonEmpty.length != all.length) {
      try {
        await _saveThreads(nonEmpty);
      } catch (_) {}
    }
    return nonEmpty;
  }

  static String newThreadId() => _uuid.v4();

  static String deriveTitle(List<ChatMessage> messages) {
    final firstUser = messages.where((m) => m.role == ChatRole.user).toList();
    if (firstUser.isEmpty) return defaultTitle;
    final text = firstUser.first.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text.isEmpty) return defaultTitle;
    return text.length > 42 ? '${text.substring(0, 42).trimRight()}…' : text;
  }
}
