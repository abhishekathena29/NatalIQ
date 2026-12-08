import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/router/nav_helpers.dart';
import 'package:natal_iq/features/auth/services/auth_service.dart';
import 'package:natal_iq/features/community/models/community_post.dart';
import 'package:natal_iq/features/community/services/community_service.dart';
import 'package:natal_iq/features/community/widgets/post_card.dart';
import 'package:natal_iq/features/home/widgets/journal_suggestions_section.dart';
import 'package:natal_iq/features/learn/models/learn_module.dart';
import 'package:natal_iq/features/learn/services/learn_content_service.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  /// Cached so rebuilds (auth changes, resume) don't resubscribe Firestore.
  late Stream<List<CommunityPost>> _postsStream;

  @override
  void initState() {
    super.initState();
    _postsStream = CommunityService.watchPosts(limit: 5);
    AuthService.instance.addListener(_onAuthChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_onAuthChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pregnancy week / due countdown are computed from "today" in build, so
    // a rebuild on resume keeps them current across midnight.
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  void _retryPosts() {
    setState(() => _postsStream = CommunityService.watchPosts(limit: 5));
  }

  static const _quickTiles = [
    (path: '/chat', label: 'Ask Aanya', icon: LucideIcons.messageCircleHeart, tone: AppTone.blush),
    (path: '/quiz', label: 'Symptom check', icon: LucideIcons.clipboardList, tone: AppTone.peach),
    (path: '/track', label: "Today's log", icon: LucideIcons.heartPulse, tone: AppTone.sage),
    (path: '/nap', label: 'Nap timer', icon: LucideIcons.moon, tone: AppTone.peach),
    (path: '/learn', label: 'Learn', icon: LucideIcons.bookOpen, tone: AppTone.blush),
  ];

  static const _modules = [
    (path: '/hospitals', label: 'Hospitals & care', icon: LucideIcons.hospital, note: 'Find care on Google Maps'),
    (path: '/community', label: 'Community', icon: LucideIcons.users, note: 'Peer support'),
    (path: '/videos', label: 'Videos & yoga', icon: LucideIcons.video, note: 'Gentle practice'),
    (path: '/reminders', label: 'Reminders', icon: LucideIcons.bell, note: 'Vitamins, water & more'),
    (path: '/caregiver', label: 'Caregiver mode', icon: LucideIcons.handHeart, note: 'For family'),
  ];

  static String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static String _trimester(int week) {
    if (week <= 13) return 'FIRST TRIMESTER';
    if (week <= 27) return 'SECOND TRIMESTER';
    return 'THIRD TRIMESTER';
  }

  static String _plural(int n, String unit) => '$n $unit${n == 1 ? '' : 's'}';

  static String _dueLabel(int days) {
    if (days < 0) return 'Past due date — check in with your doctor';
    if (days == 0) return 'Due today';
    if (days < 7) return 'Due in ${_plural(days, 'day')}';
    final weeks = days ~/ 7;
    final rest = days % 7;
    if (rest == 0) return 'Due in ${_plural(weeks, 'week')}';
    return 'Due in ${_plural(weeks, 'week')}, ${_plural(rest, 'day')}';
  }

  Widget _quickTile(BuildContext context, ({String path, String label, IconData icon, AppTone tone}) t) {
    return AppCard(
      onTap: () => navigateTo(context, t.path),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ToneIconTile(icon: t.icon, tone: t.tone),
          const SizedBox(height: 10),
          Text(
            t.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: sansFont(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            'Tap to open',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: sansFont(fontSize: 11, color: AppColors.mutedForeground),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = AuthService.instance.onboarding;
    final name = onboarding?.name.trim().isNotEmpty == true ? onboarding!.name.trim() : 'there';
    // Recomputed from today's date on every build, so the bar moves daily.
    final int? week = onboarding?.currentWeek;
    final int? daysUntilDue = onboarding?.daysUntilDue;
    final double progress = onboarding?.progress ?? 0;
    final quickTiles = _quickTiles;

    return MobileShell(
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/journal'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.primaryForeground,
        child: const Icon(LucideIcons.bookHeart),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 16, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionLabel(_greeting()),
                const SizedBox(height: 2),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: displayFont(fontSize: 30, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),

          // Hero card.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(color: AppColors.shadowCard, blurRadius: 12, offset: Offset(0, 2)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(
                      'assets/images/hero_mother.jpg',
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (week == null || daysUntilDue == null)
                            Text(
                              'Your pregnancy, week by week',
                              style: displayFont(fontSize: 20, fontWeight: FontWeight.w600),
                            )
                          else ...[
                            Text(
                              'WEEK $week · ${_trimester(week)}',
                              style: sansFont(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _ThisWeekCard(week: week),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Week $week', style: sansFont(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    _dueLabel(daysUntilDue),
                                    textAlign: TextAlign.end,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: sansFont(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: daysUntilDue < 0 ? AppColors.primary : AppColors.mutedForeground,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                height: 8,
                                color: AppColors.muted,
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: progress.clamp(0.0, 1.0),
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [AppColors.blush, AppColors.primary],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Journal + today's suggestion, right under the hero card.
          JournalSuggestionsSection(week: week),

          // Quick tiles.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            // Rows of Expanded cards (not a fixed-aspect grid) so tile height
            // follows the content at narrow widths / large text sizes.
            child: Column(
              children: [
                for (var i = 0; i < quickTiles.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _quickTile(context, quickTiles[i])),
                        const SizedBox(width: 12),
                        Expanded(
                          child: i + 1 < quickTiles.length ? _quickTile(context, quickTiles[i + 1]) : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Community preview.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 0, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(child: SectionLabel('From the community')),
                      GestureDetector(
                        onTap: () => context.go('/community'),
                        child: Text('See all', style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 168,
                  child: StreamBuilder<List<CommunityPost>>(
                    stream: _postsStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError && !snapshot.hasData) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Couldn’t load community posts right now. Check your connection and try again.',
                                style: sansFont(fontSize: 12, color: AppColors.mutedForeground),
                              ),
                              TextButton(
                                onPressed: _retryPosts,
                                style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: AppColors.primary),
                                child: Text('Try again', style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                              ),
                            ],
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.only(right: 20),
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                            ),
                          ),
                        );
                      }
                      final posts = snapshot.data!;
                      if (posts.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 20),
                          child: Text(
                            'No posts yet — be the first to share something.',
                            style: sansFont(fontSize: 12, color: AppColors.mutedForeground),
                          ),
                        );
                      }
                      return ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(right: 20),
                        itemCount: posts.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, i) {
                          final p = posts[i];
                          return SizedBox(
                            width: 260,
                            child: PostCard(post: p, onTap: () => context.push('/community/${p.communityId}/post/${p.id}')),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Care circle.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('Your care circle'),
                const SizedBox(height: 12),
                ..._modules.map((m) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => navigateTo(context, m.path),
                      child: Row(
                        children: [
                          ToneIconTile(icon: m.icon, tone: AppTone.sage),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                                Text(m.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: sansFont(fontSize: 11, color: AppColors.mutedForeground)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Text(
              'Aanya offers guidance, not diagnosis. Always consult your doctor for medical decisions.',
              textAlign: TextAlign.center,
              style: sansFont(fontSize: 11, color: AppColors.mutedForeground, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// This week's Baby Development card, shortened for the dashboard: title,
/// gentle takeaway, and a link to the full card.
class _ThisWeekCard extends StatefulWidget {
  final int week;
  const _ThisWeekCard({required this.week});

  @override
  State<_ThisWeekCard> createState() => _ThisWeekCardState();
}

class _ThisWeekCardState extends State<_ThisWeekCard> {
  static const _takeawayPrefix = 'Gentle takeaway:';

  // babyDevelopmentWeek clamps to the weeks that have lessons.
  late Future<LearnLesson?> _future = LearnContentService.babyDevelopmentWeek(widget.week);

  @override
  void didUpdateWidget(covariant _ThisWeekCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.week != widget.week) {
      _future = LearnContentService.babyDevelopmentWeek(widget.week);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LearnLesson?>(
      future: _future,
      builder: (context, snapshot) {
        final lesson = snapshot.data;
        if (lesson == null) return const SizedBox(height: 48);
        final body = lesson.body.where((p) => p.trim().isNotEmpty).toList();
        final takeaway = body.isEmpty
            ? ''
            : body.lastWhere((p) => p.startsWith(_takeawayPrefix), orElse: () => body.first);
        final takeawayText = takeaway.replaceFirst(_takeawayPrefix, '').trim();
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.push('/learn/$kBabyDevelopmentModuleId/${lesson.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lesson.title.split(' — ').last,
                style: displayFont(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              if (takeawayText.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  takeawayText,
                  style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.5),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Read this week’s card →',
                style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
            ],
          ),
        );
      },
    );
  }
}
