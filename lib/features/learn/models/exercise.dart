import 'package:flutter/material.dart';

import 'package:natal_iq/features/learn/models/learn_module.dart';

enum ExercisePhase { prenatal, postnatal }

class Exercise {
  final String id;
  final String title;
  final IconData icon;
  final ExercisePhase phase;

  /// One-line card text, e.g. "Start small. A few minutes still counts."
  final String summary;
  final String durationLabel;
  final List<String> steps;

  /// "What to remember" — shown before the first step.
  final List<String> cautions;
  final String takeaway;
  final List<LearnSource> sources;

  /// Ask "How does your body feel today?" before starting, routing to
  /// support instead of the routine if there's pain or a concern.
  final bool checkInFirst;

  const Exercise({
    required this.id,
    required this.title,
    required this.icon,
    required this.phase,
    required this.summary,
    required this.durationLabel,
    required this.steps,
    required this.cautions,
    required this.takeaway,
    required this.sources,
    this.checkInFirst = false,
  });
}

/// A curated YouTube video. Natal IQ only embeds or links to the original
/// upload — the creator stays credited on every card.
class ExerciseVideo {
  final String youtubeId;
  final String title;
  final String provider;
  final String bestFor;

  /// null means relevant both in pregnancy and after birth.
  final ExercisePhase? phase;

  /// Pelvic-floor content gets the extra "speak to a pelvic-health
  /// physiotherapist" label.
  final bool pelvicFloor;

  const ExerciseVideo({
    required this.youtubeId,
    required this.title,
    required this.provider,
    required this.bestFor,
    required this.phase,
    this.pelvicFloor = true,
  });

  String get watchUrl => 'https://www.youtube.com/watch?v=$youtubeId';
  String get thumbnailUrl => 'https://img.youtube.com/vi/$youtubeId/hqdefault.jpg';
}
