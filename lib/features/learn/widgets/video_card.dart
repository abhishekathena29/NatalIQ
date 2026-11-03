import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/services/external_links.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/features/learn/models/exercise.dart';

/// A curated YouTube video: thumbnail, title, creator credit, and
/// "Play here" (in-app player) / "Open in YouTube" buttons.
class VideoCard extends StatelessWidget {
  final ExerciseVideo video;
  final String? eyebrow;
  const VideoCard({super.key, required this.video, this.eyebrow});

  String get _phaseLabel => switch (video.phase) {
        ExercisePhase.prenatal => 'Pregnancy',
        ExercisePhase.postnatal => 'After birth',
        null => 'Pregnancy and after birth',
      };

  @override
  Widget build(BuildContext context) {
    void play() => context.push('/videos/${video.youtubeId}');
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.x2l),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: play,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    video.thumbnailUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(decoration: const BoxDecoration(gradient: appGradientSage)),
                  ),
                  Center(
                    child: Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.card.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                        boxShadow: const [BoxShadow(color: AppColors.shadowSoft, blurRadius: 20, offset: Offset(0, 4))],
                      ),
                      child: const Icon(LucideIcons.play, size: 22, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (eyebrow ?? _phaseLabel).toUpperCase(),
                  style: sansFont(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary, letterSpacing: 1.1),
                ),
                const SizedBox(height: 2),
                Text(video.title, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(video.bestFor, style: sansFont(fontSize: 12, color: AppColors.mutedForeground, height: 1.4)),
                const SizedBox(height: 6),
                Text(
                  '${video.provider} · Video · $_phaseLabel',
                  style: sansFont(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: play,
                        icon: const Icon(LucideIcons.play, size: 14),
                        label: Text('Play here', style: sansFont(fontSize: 13, fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.primaryForeground,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => ExternalLinks.open(context, video.watchUrl),
                        icon: const Icon(LucideIcons.externalLink, size: 14, color: AppColors.foreground),
                        label: Text('Open in YouTube', style: sansFont(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
