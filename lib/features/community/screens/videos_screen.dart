import 'package:flutter/material.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/learn/data/exercises_data.dart';
import 'package:natal_iq/features/learn/models/exercise.dart';
import 'package:natal_iq/features/learn/widgets/video_card.dart';

/// The full library of curated NHS exercise and pelvic-health videos,
/// grouped by when they're relevant, with "start here" picks at the top.
class VideosScreen extends StatelessWidget {
  const VideosScreen({super.key});

  static const _startHereEyebrows = ['Best first video', 'Postnatal recovery', 'Not sure where to start?'];

  @override
  Widget build(BuildContext context) {
    final sections = [
      (label: 'In pregnancy', videos: kExerciseVideos.where((v) => v.phase == ExercisePhase.prenatal)),
      (label: 'After birth', videos: kExerciseVideos.where((v) => v.phase == ExercisePhase.postnatal)),
      (label: 'Pregnancy and after birth', videos: kExerciseVideos.where((v) => v.phase == null)),
    ];

    return MobileShell(
      title: 'Videos & yoga',
      subtitle: 'NHS-made, gentle practice',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Every video is created and hosted by its original publisher on YouTube — not produced by Natal IQ. '
              'Movement should feel comfortable; stop if anything hurts or worries you.',
              style: sansFont(fontSize: 12, color: AppColors.mutedForeground, height: 1.5),
            ),
            const SizedBox(height: 20),
            SectionLabel('Start here', padding: const EdgeInsets.only(bottom: 12)),
            for (int i = 0; i < kStartHereVideos.length; i++)
              if (videoById(kStartHereVideos[i]) case final video?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: VideoCard(video: video, eyebrow: _startHereEyebrows[i]),
                ),
            for (final section in sections) ...[
              const SizedBox(height: 12),
              SectionLabel(section.label, padding: const EdgeInsets.only(bottom: 12)),
              for (final video in section.videos.where((v) => !kStartHereVideos.contains(v.youtubeId)))
                Padding(padding: const EdgeInsets.only(bottom: 12), child: VideoCard(video: video)),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
