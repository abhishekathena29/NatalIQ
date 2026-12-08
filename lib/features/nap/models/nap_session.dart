class NapSession {
  final String id;
  final DateTime startTime;
  final DateTime? endTime;
  final String? note;

  /// Optional name the user gave this nap, e.g. "Post-work nap".
  final String? label;

  /// Planned length when the nap was started as a countdown; null for an
  /// open-ended nap.
  final Duration? target;

  const NapSession({
    required this.id,
    required this.startTime,
    this.endTime,
    this.note,
    this.label,
    this.target,
  });

  bool get isRunning => endTime == null;

  Duration get duration => (endTime ?? DateTime.now()).difference(startTime);

  DateTime? get alarmAt => target == null ? null : startTime.add(target!);

  String get displayName => (label?.trim().isNotEmpty ?? false) ? label!.trim() : 'Nap';

  NapSession copyWith({DateTime? endTime, String? note}) => NapSession(
        id: id,
        startTime: startTime,
        endTime: endTime ?? this.endTime,
        note: note ?? this.note,
        label: label,
        target: target,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'startTime': startTime.millisecondsSinceEpoch,
        'endTime': endTime?.millisecondsSinceEpoch,
        'note': note,
        'label': label,
        'targetSeconds': target?.inSeconds,
      };

  /// Tolerates missing optional fields; only `id` and `startTime` are required.
  factory NapSession.fromJson(Map<String, dynamic> json) {
    final end = json['endTime'] as num?;
    final targetSeconds = json['targetSeconds'] as num?;
    return NapSession(
      id: json['id'] as String,
      startTime: DateTime.fromMillisecondsSinceEpoch((json['startTime'] as num).toInt()),
      endTime: end == null ? null : DateTime.fromMillisecondsSinceEpoch(end.toInt()),
      note: json['note'] as String?,
      label: json['label'] as String?,
      target: targetSeconds == null || targetSeconds <= 0 ? null : Duration(seconds: targetSeconds.toInt()),
    );
  }
}
