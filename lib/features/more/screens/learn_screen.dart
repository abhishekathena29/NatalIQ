import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  static const _trimesters = [
    // `lesson` is the first baby-development lesson of that trimester
    // (the module starts at week 4).
    (n: 1, weeks: '1–13', title: 'First trimester', body: 'Big changes, tiny beginnings.', tone: AppTone.blush, lesson: 'week-4'),
    (n: 2, weeks: '14–27', title: 'Second trimester', body: 'Energy returns. Feel the flutters.', tone: AppTone.peach, lesson: 'week-14'),
    (n: 3, weeks: '28–40', title: 'Third trimester', body: 'Preparing to meet your baby.', tone: AppTone.sage, lesson: 'week-28'),
  ];

  static const _modules = [
    (title: 'Nutrition & diet', icon: LucideIcons.apple, tag: '14 lessons', path: '/learn/nutrition'),
    (title: 'Common conditions', icon: LucideIcons.heartPulse, tag: '8 lessons', path: '/learn/conditions'),
    (title: 'Baby development', icon: LucideIcons.baby, tag: 'Weeks 4–41+', path: '/learn/baby-development'),
    (title: 'Mental well-being', icon: LucideIcons.brain, tag: '8 lessons', path: '/learn/wellbeing'),
    (title: 'Doctor visits', icon: LucideIcons.shield, tag: '7 lessons', path: '/learn/doctor-visits'),
    (title: 'Myths vs facts', icon: LucideIcons.sparkles, tag: '10 quick reads', path: '/learn/myths'),
    (title: 'Exercises', icon: LucideIcons.dumbbell, tag: 'Practice safely', path: '/learn/exercises'),
  ];

  static Widget _moduleCard(BuildContext context, ({String title, IconData icon, String tag, String path}) m) {
    return AppCard(
      onTap: () => context.push(m.path),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ToneIconTile(icon: m.icon, tone: AppTone.peach),
          const SizedBox(height: 10),
          Text(
            m.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: sansFont(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            m.tag,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: sansFont(fontSize: 11, color: AppColors.mutedForeground),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MobileShell(
      title: 'Learn',
      subtitle: 'Simple, trusted, kind',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, bottom: 8),
            child: SectionLabel('Trimesters'),
          ),
          // Horizontal scroller whose height follows the content (so large
          // text sizes don't clip): IntrinsicHeight + stretch keeps the cards
          // the same height as the tallest one.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final t in _trimesters) ...[
                    if (t.n > 1) const SizedBox(width: 12),
                    SizedBox(
                      width: 208,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.x2l),
                          onTap: () => context.push('/learn/baby-development/${t.lesson}'),
                          child: Ink(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: t.tone.background,
                              border: Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.circular(AppRadius.x2l),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'WEEKS ${t.weeks}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: sansFont(fontSize: 11, fontWeight: FontWeight.w700, color: t.tone.foreground.withValues(alpha: 0.7), letterSpacing: 1.1),
                                ),
                                const SizedBox(height: 4),
                                Text(t.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: displayFont(fontSize: 17, color: t.tone.foreground)),
                                const SizedBox(height: 6),
                                Text(t.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: sansFont(fontSize: 12, color: t.tone.foreground.withValues(alpha: 0.8))),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionLabel('Modules', padding: const EdgeInsets.only(bottom: 12)),
                // Rows of Expanded cards instead of a fixed-aspect grid so
                // card height follows the content at large text sizes.
                for (var i = 0; i < _modules.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _moduleCard(context, _modules[i])),
                        const SizedBox(width: 12),
                        Expanded(
                          child: i + 1 < _modules.length ? _moduleCard(context, _modules[i + 1]) : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
