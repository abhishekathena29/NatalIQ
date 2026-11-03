import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';

/// The icons a reminder can use, keyed by a stable string so stored
/// reminders keep their icon across app updates.
const reminderIcons = <String, ({IconData icon, AppTone tone})>{
  'pill': (icon: LucideIcons.pill, tone: AppTone.blush),
  'water': (icon: LucideIcons.droplet, tone: AppTone.sage),
  'walk': (icon: LucideIcons.footprints, tone: AppTone.peach),
  'meal': (icon: LucideIcons.apple, tone: AppTone.sage),
  'appointment': (icon: LucideIcons.calendarHeart, tone: AppTone.blush),
  'rest': (icon: LucideIcons.moon, tone: AppTone.peach),
};

/// A daily reminder at a fixed time of day, stored locally and delivered as
/// a local notification.
class Reminder {
  final String id;
  final String label;
  final TimeOfDay time;
  final String iconKey;
  final bool enabled;

  /// The OS notification id; fixed for the reminder's lifetime so editing or
  /// disabling can cancel exactly the notification it scheduled.
  final int notificationId;

  const Reminder({
    required this.id,
    required this.label,
    required this.time,
    required this.iconKey,
    required this.enabled,
    required this.notificationId,
  });

  IconData get icon => (reminderIcons[iconKey] ?? reminderIcons['pill']!).icon;
  AppTone get tone => (reminderIcons[iconKey] ?? reminderIcons['pill']!).tone;

  Reminder copyWith({String? label, TimeOfDay? time, String? iconKey, bool? enabled}) => Reminder(
        id: id,
        label: label ?? this.label,
        time: time ?? this.time,
        iconKey: iconKey ?? this.iconKey,
        enabled: enabled ?? this.enabled,
        notificationId: notificationId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'hour': time.hour,
        'minute': time.minute,
        'iconKey': iconKey,
        'enabled': enabled,
        'notificationId': notificationId,
      };

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
        id: json['id'] as String,
        label: json['label'] as String,
        time: TimeOfDay(hour: json['hour'] as int, minute: json['minute'] as int),
        iconKey: json['iconKey'] as String? ?? 'pill',
        enabled: json['enabled'] as bool? ?? true,
        notificationId: json['notificationId'] as int,
      );
}
