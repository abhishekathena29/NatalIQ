import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/features/learn/data/module_visuals.dart';
import 'package:natal_iq/features/learn/services/learn_content_service.dart';

/// A compact card linking to one Learn lesson by its `moduleId/lessonId`
/// path — used for "Read more" on lessons and by the symptom check.
class LessonLinkCard extends StatelessWidget {
  final String path;
  const LessonLinkCard({super.key, required this.path});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: LearnContentService.loadLessonPath(path),
      builder: (context, snapshot) {
        final found = snapshot.data;
        if (found == null) return const SizedBox.shrink();
        final visuals = visualsForModule(found.module.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            padding: const EdgeInsets.all(12),
            onTap: () => context.push('/learn/$path'),
            child: Row(
              children: [
                ToneIconTile(icon: visuals.icon, tone: visuals.tone, size: 36, iconSize: 16),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(found.lesson.title, style: sansFont(fontSize: 13, fontWeight: FontWeight.w700)),
                      Text(found.module.title, style: sansFont(fontSize: 11, color: AppColors.mutedForeground)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
              ],
            ),
          ),
        );
      },
    );
  }
}
