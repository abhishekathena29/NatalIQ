import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/features/auth/services/auth_service.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/community/models/community.dart';
import 'package:natal_iq/features/community/models/community_post.dart';
import 'package:natal_iq/features/community/services/community_service.dart';
import 'package:natal_iq/features/community/widgets/community_avatar.dart';
import 'package:natal_iq/features/community/widgets/join_button.dart';
import 'package:natal_iq/features/community/widgets/post_card.dart';

/// One community's own post feed, with a join/leave header, an options menu
/// (leave; change image for the creator), and a compose FAB.
class CommunityFeedScreen extends StatelessWidget {
  final String communityId;
  const CommunityFeedScreen({super.key, required this.communityId});

  Future<void> _changeImage(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final image = await pickCommunityImage();
      if (image == null) return;
      await CommunityService.setCommunityImage(communityId, image);
    } on StateError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text("Couldn't update the image. Please try again.")));
    }
  }

  Future<void> _leave(BuildContext context, Community community) async {
    if (!await confirmLeaveCommunity(context, community.name)) return;
    await CommunityService.leaveCommunity(communityId);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('You left ${community.name}.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Community?>(
      stream: CommunityService.watchCommunity(communityId),
      builder: (context, communitySnapshot) {
        final community = communitySnapshot.data;
        return MobileShell(
          title: community?.name ?? 'Community',
          floatingActionButton: FloatingActionButton(
            onPressed: () => context.push('/community/$communityId/compose'),
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.primaryForeground,
            child: const Icon(LucideIcons.plus),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (community != null) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CommunityAvatar.of(community, size: 56),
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
                      JoinButton(communityId: communityId, communityName: community.name),
                      StreamBuilder<bool>(
                        stream: CommunityService.watchIsMember(communityId),
                        builder: (context, memberSnapshot) {
                          final isMember = memberSnapshot.data ?? false;
                          final isCreator = community.creatorUid == AuthService.instance.uid;
                          if (!isMember && !isCreator) return const SizedBox.shrink();
                          return PopupMenuButton<String>(
                            icon: const Icon(LucideIcons.ellipsisVertical, size: 18, color: AppColors.mutedForeground),
                            color: AppColors.card,
                            onSelected: (value) {
                              switch (value) {
                                case 'image':
                                  _changeImage(context);
                                case 'remove-image':
                                  CommunityService.setCommunityImage(communityId, null);
                                case 'leave':
                                  _leave(context, community);
                              }
                            },
                            itemBuilder: (_) => [
                              if (isCreator)
                                PopupMenuItem(
                                  value: 'image',
                                  child: Text(community.imageUrl == null ? 'Add community image' : 'Change image', style: sansFont(fontSize: 14)),
                                ),
                              if (isCreator && community.imageUrl != null)
                                PopupMenuItem(value: 'remove-image', child: Text('Remove image', style: sansFont(fontSize: 14))),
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
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(color: AppColors.border, height: 1),
                  ),
                ],
                StreamBuilder<List<CommunityPost>>(
                  stream: CommunityService.watchPosts(communityId: communityId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final posts = snapshot.data ?? const <CommunityPost>[];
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
                          .map((p) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: PostCard(
                                  post: p,
                                  bodyMaxLines: 6,
                                  onTap: () => context.push('/community/$communityId/post/${p.id}'),
                                ),
                              ))
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
