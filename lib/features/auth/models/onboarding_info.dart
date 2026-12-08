import 'package:cloud_firestore/cloud_firestore.dart';

/// The answers collected during onboarding, plus the due date that drives
/// every "week N" in the app. [dueDate] is the source of truth: the current
/// week is always computed from it so it advances on its own.
class OnboardingInfo {
  final String name;

  /// Week at the time [dueDate] was last set (kept for backward
  /// compatibility with older docs/readers). Use [currentWeek] instead.
  final int pregnancyWeek;
  final bool firstPregnancy;

  /// Estimated due date (date only, local).
  final DateTime dueDate;

  OnboardingInfo({required this.name, required this.pregnancyWeek, required this.firstPregnancy, DateTime? dueDate})
    : dueDate = _dateOnly(dueDate ?? dueDateFromWeek(pregnancyWeek));

  static const _fullTermDays = 280;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Due date for someone who is [week] weeks pregnant today.
  static DateTime dueDateFromWeek(int week, {DateTime? now}) {
    final n = now ?? DateTime.now();
    return DateTime(n.year, n.month, n.day + (40 - week) * 7);
  }

  /// Days from today until [dueDate] (negative once it has passed).
  int get daysUntilDue {
    final now = DateTime.now();
    // Compare as UTC calendar dates so DST shifts can't shave off a day.
    final today = DateTime.utc(now.year, now.month, now.day);
    final due = DateTime.utc(dueDate.year, dueDate.month, dueDate.day);
    return due.difference(today).inDays;
  }

  /// Gestational week today, clamped to 1..42.
  int get currentWeek => ((_fullTermDays - daysUntilDue) ~/ 7).clamp(1, 42);

  /// Fraction of a 40-week pregnancy completed, 0..1.
  double get progress => ((_fullTermDays - daysUntilDue) / _fullTermDays).clamp(0.0, 1.0);

  OnboardingInfo copyWith({String? name, bool? firstPregnancy, DateTime? dueDate}) {
    final newDue = dueDate ?? this.dueDate;
    return OnboardingInfo(
      name: name ?? this.name,
      pregnancyWeek: dueDate == null ? pregnancyWeek : _weekFor(newDue),
      firstPregnancy: firstPregnancy ?? this.firstPregnancy,
      dueDate: newDue,
    );
  }

  static int _weekFor(DateTime dueDate) => OnboardingInfo(name: '', pregnancyWeek: 1, firstPregnancy: true, dueDate: dueDate).currentWeek;

  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
    'name': name,
    'pregnancyWeek': pregnancyWeek,
    'firstPregnancy': firstPregnancy,
    'dueDate': formatDate(dueDate),
  };

  /// Parses a stored due date: 'yyyy-MM-dd' (or any ISO) string, Firestore
  /// Timestamp, DateTime or epoch millis. Returns null when unusable.
  static DateTime? parseDate(Object? raw) {
    try {
      DateTime? d;
      if (raw is Timestamp) {
        d = raw.toDate();
      } else if (raw is DateTime) {
        d = raw;
      } else if (raw is String) {
        d = DateTime.tryParse(raw.trim());
      } else if (raw is int) {
        d = DateTime.fromMillisecondsSinceEpoch(raw);
      }
      if (d == null) return null;
      d = d.toLocal();
      // Sanity: reject absurd dates (corrupt data).
      if (d.year < 2000 || d.year > 2100) return null;
      return _dateOnly(d);
    } catch (_) {
      return null;
    }
  }

  static int? _parseWeek(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  /// Whether [json] carries a stored due date (legacy docs only have a week).
  static bool hasStoredDueDate(Map<String, dynamic> json) => parseDate(json['dueDate']) != null;

  /// Null when [json] doesn't look like a completed onboarding (e.g. a users
  /// doc that only holds unrelated fields). Never throws.
  static OnboardingInfo? tryFromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final due = parseDate(json['dueDate']);
    final week = _parseWeek(json['pregnancyWeek']);
    if (due == null && week == null) return null;
    return OnboardingInfo.fromJson(json);
  }

  /// Tolerant parse: missing or malformed fields fall back to safe defaults.
  /// A missing due date is derived from the stored week as of today.
  factory OnboardingInfo.fromJson(Map<String, dynamic> json) {
    final rawName = json['name'];
    final rawFirst = json['firstPregnancy'];
    final week = (_parseWeek(json['pregnancyWeek']) ?? 12).clamp(1, 42);
    return OnboardingInfo(
      name: rawName is String ? rawName : '',
      pregnancyWeek: week,
      firstPregnancy: rawFirst is bool ? rawFirst : true,
      dueDate: parseDate(json['dueDate']),
    );
  }
}
