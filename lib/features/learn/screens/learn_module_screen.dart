import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/auth/services/auth_service.dart';
import 'package:natal_iq/features/learn/models/learn_module.dart';
import 'package:natal_iq/features/learn/services/learn_content_service.dart';
import 'package:natal_iq/features/learn/widgets/not_found_view.dart';

/// Lists the lessons inside one Learn module (e.g. Nutrition & Diet). For
/// Baby Development, the card for the user's current week is marked.
class LearnModuleScreen extends StatelessWidget {
  final String moduleId;
  const LearnModuleScreen({super.key, required this.moduleId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LearnModule?>(
      future: LearnContentService.loadModule(moduleId),
      builder: (context, snapshot) {
        final module = snapshot.data;
        final isWeekly = moduleId == kBabyDevelopmentModuleId;
        final currentWeek = AuthService.instance.onboarding?.currentWeek;
        final loading = snapshot.connectionState != ConnectionState.done && !snapshot.hasData;
        final currentLessonId = isWeekly && module != null && currentWeek != null && module.lessons.isNotEmpty
            ? module.lessons.lastWhere((l) => l.number <= currentWeek, orElse: () => module.lessons.first).id
            : null;
        return MobileShell(
          title: module?.title ?? 'Learn',
          subtitle: module != null ? '${module.lessons.length} ${isWeekly ? 'weekly cards' : 'lessons'}' : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: module == null
                ? (loading
                      ? const LoadingView()
                      : const NotFoundView(title: 'Topic not found', message: 'This Learn topic may have moved or been removed.'))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: module.lessons
                        .map(
                          (lesson) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppCard(
                              onTap: () => context.push('/learn/$moduleId/${lesson.id}'),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(color: AppColors.blush, borderRadius: BorderRadius.circular(AppRadius.lg)),
                                    child: Text(
                                      isWeekly && lesson.number >= 41 ? '41+' : '${lesson.number}',
                                      style: sansFont(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.blushForeground),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      isWeekly ? lesson.title.split(' — ').last : lesson.title,
                                      style: sansFont(fontSize: 14, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  if (lesson.id == currentLessonId)
                                    Container(
                                      margin: const EdgeInsets.only(left: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(999)),
                                      child: Text(
                                        'This week',
                                        style: sansFont(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primaryForeground),
                                      ),
                                    ),
                                  const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
                                ],
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
        );
      },
    );
  }
}
