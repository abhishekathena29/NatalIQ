import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/services/external_links.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/hospitals/widgets/maternity_contact_card.dart';
import 'package:natal_iq/features/learn/data/module_visuals.dart';
import 'package:natal_iq/features/learn/models/learn_module.dart';
import 'package:natal_iq/features/learn/services/learn_content_service.dart';
import 'package:natal_iq/features/learn/widgets/lesson_link_card.dart';
import 'package:natal_iq/features/learn/widgets/not_found_view.dart';

const _takeawayPrefixes = [
  'Quick takeaway:',
  'The myth:',
  'The fact:',
  'Why people believe it:',
  'What is more accurate:',
  'Keep it kind:',
];

const _gentleTakeaway = 'Gentle takeaway:';

/// Full content for a single lesson: an illustrated header, body paragraphs,
/// key points, extra callouts (examples, question lists), related reads,
/// safety notes, and linked sources.
class LearnLessonScreen extends StatelessWidget {
  final String moduleId;
  final String lessonId;
  const LearnLessonScreen({super.key, required this.moduleId, required this.lessonId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LearnModule?>(
      future: LearnContentService.loadModule(moduleId),
      builder: (context, snapshot) {
        final module = snapshot.data;
        LearnLesson? lesson;
        if (module != null) {
          for (final l in module.lessons) {
            if (l.id == lessonId) {
              lesson = l;
              break;
            }
          }
        }

        final loading = snapshot.connectionState != ConnectionState.done && !snapshot.hasData;
        return MobileShell(
          title: lesson?.title ?? 'Lesson',
          subtitle: module?.title,
          child: lesson == null
              ? (loading
                    ? const LoadingView()
                    : const NotFoundView(
                        title: 'Lesson not found',
                        message: "This lesson may have moved or been removed. Browse Learn for the latest version.",
                      ))
              : Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _LessonHeader(moduleId: moduleId, module: module!, lesson: lesson),
                      const SizedBox(height: 20),
                      for (final para in lesson.body) ...[_LessonParagraph(text: para), const SizedBox(height: 12)],
                      if (lesson.keyPoints.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _Callout(
                          icon: LucideIcons.lightbulb,
                          tone: AppTone.sage,
                          heading: 'What this means for you',
                          items: lesson.keyPoints,
                        ),
                        const SizedBox(height: 16),
                      ],
                      for (final extra in lesson.extras) ...[
                        _Callout(icon: LucideIcons.sparkles, tone: AppTone.peach, heading: extra.heading, items: extra.items),
                        const SizedBox(height: 16),
                      ],
                      if (lesson.movementCard) ...[
                        const MaternityContactCard(
                          message:
                              'Notice your baby’s usual pattern. If movements are reduced, stopped, or changed, '
                              'call your midwife or maternity unit now — do not wait until the next day.',
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (lesson.related.isNotEmpty) ...[
                        SectionLabel('Read more', padding: const EdgeInsets.only(bottom: 8)),
                        for (final path in lesson.related) LessonLinkCard(path: path),
                        const SizedBox(height: 8),
                      ],
                      if (module.safetyNote != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(AppRadius.x2l)),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(LucideIcons.shieldCheck, size: 16, color: AppColors.mutedForeground),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  module.safetyNote!,
                                  style: sansFont(fontSize: 12, color: AppColors.mutedForeground, height: 1.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (lesson.sources.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        SectionLabel('Sources reviewed'),
                        const SizedBox(height: 8),
                        for (final source in lesson.sources) _SourceTile(source: source),
                      ],
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// A soft illustrated banner at the top of each lesson — the module's icon
/// on its colour, with the week number for Baby Development cards.
class _LessonHeader extends StatelessWidget {
  final String moduleId;
  final LearnModule module;
  final LearnLesson lesson;
  const _LessonHeader({required this.moduleId, required this.module, required this.lesson});

  @override
  Widget build(BuildContext context) {
    final visuals = visualsForModule(moduleId);
    final isWeekly = moduleId == kBabyDevelopmentModuleId;
    final gradient = switch (visuals.tone) {
      AppTone.sage => appGradientSage,
      AppTone.blush => appGradientBlush,
      AppTone.peach => appGradientWarm,
    };
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 132),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(AppRadius.x2l)),
      child: Stack(
        children: [
          Positioned(right: -18, bottom: -22, child: Icon(visuals.icon, size: 150, color: AppColors.card.withValues(alpha: 0.35))),
          Padding(
            padding: const EdgeInsets.all(18),
            // Grows with large text instead of clipping at a fixed height.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 132 - 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.card.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(999)),
                    child: Text(
                      isWeekly ? 'WEEK BY WEEK' : 'LESSON ${lesson.number} OF ${module.lessons.length}',
                      style: sansFont(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary, letterSpacing: 1.1),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isWeekly)
                    Text(
                      lesson.number >= 41 ? 'Week 41+' : 'Week ${lesson.number}',
                      style: displayFont(fontSize: 30, fontWeight: FontWeight.w600, color: visuals.tone.foreground),
                    )
                  else
                    ToneIconTile(icon: visuals.icon, tone: visuals.tone, size: 48, iconSize: 22),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonParagraph extends StatelessWidget {
  final String text;
  const _LessonParagraph({required this.text});

  @override
  Widget build(BuildContext context) {
    if (text.startsWith(_gentleTakeaway)) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.blush.withValues(alpha: 0.5),
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppRadius.x2l),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(LucideIcons.heart, size: 16, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text.substring(_gentleTakeaway.length).trim(),
                style: displayFont(fontSize: 16, height: 1.45, color: AppColors.blushForeground),
              ),
            ),
          ],
        ),
      );
    }
    for (final prefix in _takeawayPrefixes) {
      if (text.startsWith(prefix)) {
        final rest = text.substring(prefix.length);
        return Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: prefix,
                style: sansFont(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary, height: 1.6),
              ),
              TextSpan(text: rest),
            ],
          ),
          style: sansFont(fontSize: 14, height: 1.6, color: AppColors.foreground),
        );
      }
    }
    if (text.startsWith('• ')) {
      return Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text('•  ${text.substring(2)}', style: sansFont(fontSize: 14, height: 1.6)),
      );
    }
    return Text(text, style: sansFont(fontSize: 14, height: 1.6));
  }
}

class _Callout extends StatelessWidget {
  final IconData icon;
  final AppTone tone;
  final String heading;
  final List<String> items;

  const _Callout({required this.icon, required this.tone, required this.heading, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(AppRadius.x2l),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: tone.foreground),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  heading,
                  style: sansFont(fontSize: 13, fontWeight: FontWeight.w700, color: tone.foreground),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('•  $item', style: sansFont(fontSize: 13, height: 1.5, color: tone.foreground)),
            ),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final LearnSource source;
  const _SourceTile({required this.source});

  @override
  Widget build(BuildContext context) {
    final url = source.url;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(source.text, style: sansFont(fontSize: 11, color: AppColors.mutedForeground, height: 1.4)),
          if (url != null)
            GestureDetector(
              onTap: () => ExternalLinks.open(context, url),
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        'Read the original · ${Uri.tryParse(url)?.host.replaceFirst('www.', '') ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: sansFont(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(LucideIcons.externalLink, size: 11, color: AppColors.primary),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
