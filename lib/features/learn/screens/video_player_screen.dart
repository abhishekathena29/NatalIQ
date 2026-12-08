import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
  late final YoutubePlayerController _controller;
  StreamSubscription<YoutubePlayerValue>? _sub;

  /// Set when we can't reach YouTube (no connection) or the player reports
  /// an error, so a friendly fallback replaces the blank player.
  bool _offline = false;
  bool _playerError = false;

  String get _youtubeUrl => 'https://www.youtube.com/watch?v=${widget.youtubeId}';

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController(
      key: widget.youtubeId,
      params: const YoutubePlayerParams(showFullscreenButton: true, strictRelatedVideos: true),
      onWebResourceError: (error) {
        if (error.isForMainFrame ?? true) _markOffline();
      },
    )..cueVideoById(videoId: widget.youtubeId);
    _sub = _controller.stream.listen((value) {
      if (value.hasError && !_playerError && mounted) setState(() => _playerError = true);
    });
    _checkConnection();
  }

  void _markOffline() {
    if (mounted && !_offline) setState(() => _offline = true);
  }

  /// Simple connectivity heuristic: can we resolve YouTube's host?
  Future<void> _checkConnection() async {
    if (kIsWeb) return;
    try {
      final result = await InternetAddress.lookup('www.youtube.com').timeout(const Duration(seconds: 5));
      if (result.isEmpty || result.first.rawAddress.isEmpty) _markOffline();
    } catch (_) {
      _markOffline();
    }
  }

  /// Rebuilds the screen from scratch so the player web view reloads.
  void _retry() {
    context.pushReplacement('/videos/${widget.youtubeId}');
  }

  @override
  void dispose() {
    _sub?.cancel();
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
            if (_offline || _playerError)
              _VideoUnavailable(
                offline: _offline,
                onOpenYouTube: () => ExternalLinks.open(context, _youtubeUrl),
                onRetry: _retry,
              )
            else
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
                    onTap: () => ExternalLinks.open(context, _youtubeUrl),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Open original video on YouTube',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                          ),
                        ),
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

class _VideoUnavailable extends StatelessWidget {
  final bool offline;
  final VoidCallback onOpenYouTube;
  final VoidCallback onRetry;
  const _VideoUnavailable({required this.offline, required this.onOpenYouTube, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.muted,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.x2l),
      ),
      child: Column(
        children: [
          Icon(offline ? LucideIcons.wifiOff : LucideIcons.videoOff, size: 28, color: AppColors.mutedForeground),
          const SizedBox(height: 10),
          Text(
            offline ? "You're offline" : "This video can't play here",
            textAlign: TextAlign.center,
            style: sansFont(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            offline
                ? 'Connect to the internet to watch, or open it in the YouTube app.'
                : 'You can still watch it in the YouTube app.',
            textAlign: TextAlign.center,
            style: sansFont(fontSize: 12, color: AppColors.mutedForeground, height: 1.4),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: onOpenYouTube,
                child: Text('Open in YouTube', style: sansFont(fontSize: 13, fontWeight: FontWeight.w700)),
              ),
              if (offline)
                OutlinedButton(
                  onPressed: onRetry,
                  child: Text('Try again', style: sansFont(fontSize: 13, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
