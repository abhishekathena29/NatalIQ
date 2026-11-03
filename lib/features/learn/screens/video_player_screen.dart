import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import 'package:natal_iq/core/services/external_links.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/learn/data/exercises_data.dart';
import 'package:natal_iq/features/learn/models/exercise.dart';

/// Plays one curated YouTube video in-app (the original upload, so the
/// creator keeps the view), with the attribution and safety labels that go
/// under every video.
class VideoPlayerScreen extends StatefulWidget {
  final String youtubeId;
  const VideoPlayerScreen({super.key, required this.youtubeId});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final YoutubePlayerController _controller = YoutubePlayerController.fromVideoId(
    videoId: widget.youtubeId,
    params: const YoutubePlayerParams(showFullscreenButton: true, strictRelatedVideos: true),
  );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = videoById(widget.youtubeId);
    final safetyLabels = [
      if (video?.phase != ExercisePhase.postnatal) kPrenatalVideoSafety,
      if (video?.phase != ExercisePhase.prenatal) kPostnatalVideoSafety,
      if (video?.pelvicFloor ?? false) kPelvicFloorVideoSafety,
    ];

    return MobileShell(
      title: 'Video',
      subtitle: video?.provider,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.x2l),
              child: YoutubePlayer(controller: _controller),
            ),
            const SizedBox(height: 16),
            if (video != null) ...[
              Text(video.title, style: displayFont(fontSize: 19, height: 1.3)),
              const SizedBox(height: 6),
              Text(video.bestFor, style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.5)),
              const SizedBox(height: 16),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.muted,
                borderRadius: BorderRadius.circular(AppRadius.x2l),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionLabel('External YouTube video'),
                  const SizedBox(height: 6),
                  if (video != null) Text('Created by: ${video.provider}', style: sansFont(fontSize: 12)),
                  Text('Hosted by: YouTube', style: sansFont(fontSize: 12)),
                  Text('This video is not produced by Natal IQ.', style: sansFont(fontSize: 12)),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => ExternalLinks.open(context, 'https://www.youtube.com/watch?v=${widget.youtubeId}'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Open original video on YouTube',
                            style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                        const SizedBox(width: 4),
                        const Icon(LucideIcons.externalLink, size: 12, color: AppColors.primary),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (final label in safetyLabels)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.peach.withValues(alpha: 0.4),
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(AppRadius.x2l),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(LucideIcons.shieldCheck, size: 16, color: AppColors.peachForeground),
                    const SizedBox(width: 8),
                    Expanded(child: Text(label, style: sansFont(fontSize: 12, color: AppColors.peachForeground, height: 1.45))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
