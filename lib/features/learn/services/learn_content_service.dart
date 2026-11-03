import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'package:natal_iq/features/learn/models/learn_module.dart';

/// Loads the Learn section's lesson content from the bundled JSON asset
/// (generated from the Natal IQ App Research document), caching it in memory
/// for the life of the app.
const kBabyDevelopmentModuleId = 'baby-development';

class LearnContentService {
  LearnContentService._();

  static List<LearnModule>? _cached;

  static Future<List<LearnModule>> loadModules() async {
    if (_cached != null) return _cached!;
    final raw = await rootBundle.loadString('assets/data/learn_content.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    _cached = decoded.map((e) => LearnModule.fromJson(e as Map<String, dynamic>)).toList();
    return _cached!;
  }

  static Future<LearnModule?> loadModule(String moduleId) async {
    final modules = await loadModules();
    for (final m in modules) {
      if (m.id == moduleId) return m;
    }
    return null;
  }

  /// Resolves a `moduleId/lessonId` path (as used in [LearnLesson.related]).
  static Future<({LearnModule module, LearnLesson lesson})?> loadLessonPath(String path) async {
    final parts = path.split('/');
    if (parts.length != 2) return null;
    final module = await loadModule(parts[0]);
    if (module == null) return null;
    for (final l in module.lessons) {
      if (l.id == parts[1]) return (module: module, lesson: l);
    }
    return null;
  }

  /// The Baby Development card for [week], clamped to the weeks covered
  /// (4 to 41+).
  static Future<LearnLesson?> babyDevelopmentWeek(int week) async {
    final module = await loadModule(kBabyDevelopmentModuleId);
    if (module == null || module.lessons.isEmpty) return null;
    final lessons = module.lessons;
    final clamped = week.clamp(lessons.first.number, lessons.last.number);
    return lessons.firstWhere((l) => l.number == clamped, orElse: () => lessons.first);
  }
}
