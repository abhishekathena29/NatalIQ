import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/community/models/community.dart';
import 'package:natal_iq/features/community/models/community_post.dart';
import 'package:natal_iq/features/community/services/community_service.dart';
import 'package:natal_iq/features/community/widgets/community_avatar.dart';
import 'package:natal_iq/features/community/widgets/join_button.dart';
import 'package:natal_iq/features/community/widgets/moderation.dart';
import 'package:natal_iq/features/community/widgets/post_card.dart';

/// One community's own post feed, with a join/leave header, an options menu
/// (leave; change image for the creator), and a compose FAB.
class CommunityFeedScreen extends StatefulWidget {
  final String communityId;
  const CommunityFeedScreen({super.key, required this.communityId});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  late Stream<Community?> _community;
  late Stream<List<CommunityPost>> _posts;
  late Stream<bool> _isMember;
  bool _updatingImage = false;

  String get _communityId => widget.communityId;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant CommunityFeedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.communityId != widget.communityId) _subscribe();
  }

  void _subscribe() {
    _community = CommunityService.watchCommunity(_communityId);
    _posts = CommunityService.watchPosts(communityId: _communityId);
    _isMember = CommunityService.watchIsMember(_communityId);
  }

  void _retry() => setState(_subscribe);

  void _snack(ScaffoldMessengerState messenger, String text) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _setImage({required bool remove}) async {
    if (_updatingImage) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final image = remove ? null : await pickCommunityImage();
      if (!remove && image == null) return;
      if (!mounted) return;
      setState(() => _updatingImage = true);
      await CommunityService.setCommunityImage(_communityId, image);
      _snack(messenger, remove ? 'Image removed.' : 'Image updated.');
    } on StateError catch (e) {
      _snack(messenger, e.message);
    } catch (_) {
      _snack(messenger, "Couldn't update the image. Please try again.");
    } finally {
      if (mounted) setState(() => _updatingImage = false);
    }
  }

  Future<void> _leave(Community community) async {
    if (!await confirmLeaveCommunity(context, community.name)) return;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await CommunityService.leaveCommunity(_communityId);
      _snack(messenger, 'You left ${community.name}.');
    } catch (_) {
      _snack(messenger, "Couldn't leave ${community.name}. Please try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Community?>(
      stream: _community,
      builder: (context, communitySnapshot) {
        // The stream emits null for a missing doc, so "loading" means no
        // event yet rather than "no data".
        final loading = communitySnapshot.connectionState == ConnectionState.waiting && !communitySnapshot.hasError;
        final community = communitySnapshot.data;
        final missing = !loading && !communitySnapshot.hasError && community == null;

        Widget body;
        if (communitySnapshot.hasError) {
          body = CommunityErrorState(
            message: "Couldn't load this community. Check your connection and try again.",
            onRetry: _retry,
          );
        } else if (loading) {
          body = const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          );
        } else if (missing) {
          body = const CommunityUnavailableState(message: 'This community is no longer available.');
        } else {
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(community!),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(color: AppColors.border, height: 1),
              ),
              _buildPosts(),
            ],
          );
        }

        return MobileShell(
          title: community?.name ?? 'Community',
          floatingActionButton: community == null
              ? null
              : FloatingActionButton(
                  onPressed: () => context.push('/community/$_communityId/compose'),
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.primaryForeground,
                  tooltip: 'New post',
                  child: const Icon(LucideIcons.plus),
                ),
          child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), child: body),
        );
      },
    );
  }

  Widget _buildHeader(Community community) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            CommunityAvatar.of(community, size: 56),
            if (_updatingImage)
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                alignment: Alignment.center,
                child: const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (community.description.isNotEmpty)
                Text(
                  community.description,
                  style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.4),
                ),
              const SizedBox(height: 6),
              Text(
                '${community.memberCount} ${community.memberCount == 1 ? 'member' : 'members'}',
                style: sansFont(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        JoinButton(communityId: _communityId, communityName: community.name),
        StreamBuilder<bool>(
          stream: _isMember,
          builder: (context, memberSnapshot) {
            final isMember = memberSnapshot.data ?? false;
            final isCreator = CommunityService.isCreator(community);
            if (!isMember && !isCreator) return const SizedBox.shrink();
            return PopupMenuButton<String>(
              icon: const Icon(LucideIcons.ellipsisVertical, size: 18, color: AppColors.mutedForeground),
              tooltip: 'Community options',
              color: AppColors.card,
              onSelected: (value) {
                switch (value) {
                  case 'image':
                    _setImage(remove: false);
                  case 'remove-image':
                    _setImage(remove: true);
                  case 'leave':
                    _leave(community);
                }
              },
              itemBuilder: (_) => [
                if (isCreator)
                  PopupMenuItem(
                    value: 'image',
                    enabled: !_updatingImage,
                    child: Text(
                      community.imageUrl == null ? 'Add community image' : 'Change image',
                      style: sansFont(fontSize: 14),
                    ),
                  ),
                if (isCreator && community.imageUrl != null)
                  PopupMenuItem(
                    value: 'remove-image',
                    enabled: !_updatingImage,
                    child: Text('Remove image', style: sansFont(fontSize: 14)),
                  ),
                if (isMember)
                  PopupMenuItem(
                    value: 'leave',
                    child: Text('Leave community', style: sansFont(fontSize: 14, color: AppColors.destructive)),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildPosts() {
    return StreamBuilder<List<CommunityPost>>(
      stream: _posts,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return CommunityErrorState(
            message: "Couldn't load posts. Check your connection and try again.",
            onRetry: _retry,
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final posts = snapshot.data!;
        if (posts.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'No posts yet. Be the first to share something.',
                textAlign: TextAlign.center,
                style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
              ),
            ),
          );
        }
        return Column(
          children: posts
              .map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PostCard(
                    post: p,
                    bodyMaxLines: 6,
                    onTap: () => context.push('/community/$_communityId/post/${p.id}'),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}
