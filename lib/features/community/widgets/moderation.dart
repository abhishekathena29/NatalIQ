import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/features/auth/services/auth_service.dart';
import 'package:natal_iq/features/community/services/community_service.dart';

/// Report reasons offered to users (stored verbatim in `reports.reason`).
const kReportReasons = ['Spam', 'Harassment or hate', 'Harmful medical misinformation', 'Sexual content', 'Other'];

/// Max lengths for user-generated text.
const kMaxPostLength = 2000;
const kMaxCommentLength = 1000;

void _snack(ScaffoldMessengerState messenger, String text) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

// ---- Community guidelines ---------------------------------------------------

const _guidelines = [
  (LucideIcons.heart, 'Be kind and supportive. Everyone here is on their own journey.'),
  (
    LucideIcons.stethoscope,
    "Share experiences, not medical advice. Don't spread health misinformation — always point people to their doctor.",
  ),
  (LucideIcons.ban, 'No harassment, hate, spam, or sexual content.'),
  (LucideIcons.shieldCheck, 'Content that breaks these rules may be removed and accounts may be restricted.'),
  (LucideIcons.flag, 'See something harmful? Use the ⋯ menu to report it or block the person.'),
];

/// Shows the guidelines. With [requireAgreement] the primary action is
/// "I agree" and the result says whether the user agreed.
Future<bool> showCommunityGuidelines(BuildContext context, {bool requireAgreement = false}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.card,
      title: Text('Community guidelines', style: displayFont(fontSize: 20)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (icon, text) in _guidelines)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(icon, size: 16, color: AppColors.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(text, style: sansFont(fontSize: 13, height: 1.4))),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: requireAgreement
          ? [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(
                  'Cancel',
                  style: sansFont(fontWeight: FontWeight.w700, color: AppColors.mutedForeground),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  'I agree',
                  style: sansFont(fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
              ),
            ]
          : [
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  'Got it',
                  style: sansFont(fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
              ),
            ],
    ),
  );
  return result == true;
}

/// Gate for a user's first post/comment: returns true if they've already
/// accepted the guidelines, or accept them now (persisted to Firestore +
/// SharedPreferences). Returns false if they cancel or saving fails.
Future<bool> ensureGuidelinesAccepted(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  if (await CommunityService.hasAcceptedGuidelines()) return true;
  if (!context.mounted) return false;
  final agreed = await showCommunityGuidelines(context, requireAgreement: true);
  if (!agreed) return false;
  try {
    await CommunityService.acceptGuidelines();
    return true;
  } catch (_) {
    _snack(messenger, "Couldn't save that right now. Please check your connection and try again.");
    return false;
  }
}

// ---- ⋯ menu on posts and comments -----------------------------------------

/// "⋯" menu for a post or comment: Report / Block for other people's
/// content, Delete for your own.
class ContentActionsButton extends StatelessWidget {
  /// 'post' or 'comment'.
  final String type;
  final String targetId;
  final String postId;
  final String communityId;
  final String authorUid;
  final String authorName;
  final double iconSize;

  /// Called after the item was deleted (e.g. to pop the detail screen).
  final VoidCallback? onDeleted;

  const ContentActionsButton({
    super.key,
    required this.type,
    required this.targetId,
    required this.postId,
    required this.communityId,
    required this.authorUid,
    required this.authorName,
    this.iconSize = 16,
    this.onDeleted,
  });

  bool get _isOwn => authorUid.isNotEmpty && authorUid == AuthService.instance.uid;
  String get _noun => type == 'post' ? 'post' : 'comment';

  Future<void> _report(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await CommunityService.hasReported(type: type, targetId: targetId)) {
      _snack(messenger, "You've already reported this $_noun. Thanks for letting us know.");
      return;
    }
    if (!context.mounted) return;
    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.card,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text('Report this $_noun', style: displayFont(fontSize: 20)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  "Why are you reporting it? Reports are anonymous to the author.",
                  style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
                ),
              ),
              for (final r in kReportReasons)
                ListTile(
                  title: Text(r, style: sansFont(fontSize: 14)),
                  trailing: const Icon(LucideIcons.chevronRight, size: 16, color: AppColors.mutedForeground),
                  onTap: () => Navigator.pop(ctx, r),
                ),
            ],
          ),
        ),
      ),
    );
    if (reason == null) return;
    try {
      final filed = await CommunityService.reportContent(
        type: type,
        targetId: targetId,
        postId: postId,
        communityId: communityId,
        authorUid: authorUid,
        reason: reason,
      );
      _snack(
        messenger,
        filed ? "Thanks for reporting. We'll review this $_noun." : "You've already reported this $_noun.",
      );
    } catch (_) {
      _snack(messenger, "Couldn't send your report. Please try again.");
    }
  }

  Future<void> _block(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Block $authorName?', style: displayFont(fontSize: 18)),
        content: Text(
          "You won't see their posts or comments anywhere in Community. They won't be notified. "
          'You can unblock them later from Community → Blocked members.',
          style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: sansFont(fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Block',
              style: sansFont(fontWeight: FontWeight.w700, color: AppColors.destructive),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await CommunityService.blockUser(blockedUid: authorUid, name: authorName);
      _snack(messenger, 'You blocked $authorName.');
    } catch (_) {
      _snack(messenger, "Couldn't block $authorName. Please try again.");
    }
  }

  Future<void> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Delete this $_noun?', style: displayFont(fontSize: 18)),
        content: Text(
          type == 'post'
              ? 'Your post and all its replies and likes will be permanently removed.'
              : 'Your comment will be permanently removed.',
          style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: sansFont(fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: sansFont(fontWeight: FontWeight.w700, color: AppColors.destructive),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (type == 'post') {
        await CommunityService.deletePost(postId);
      } else {
        await CommunityService.deleteComment(postId: postId, commentId: targetId);
      }
      _snack(messenger, type == 'post' ? 'Post deleted.' : 'Comment deleted.');
      onDeleted?.call();
    } catch (_) {
      _snack(messenger, "Couldn't delete this $_noun. Please try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final own = _isOwn;
    return PopupMenuButton<String>(
      tooltip: 'More options',
      icon: Icon(LucideIcons.ellipsis, size: iconSize, color: AppColors.mutedForeground),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 160),
      color: AppColors.card,
      onSelected: (value) {
        switch (value) {
          case 'report':
            _report(context);
          case 'block':
            _block(context);
          case 'delete':
            _delete(context);
        }
      },
      itemBuilder: (_) => [
        if (own)
          PopupMenuItem(
            value: 'delete',
            child: Text('Delete', style: sansFont(fontSize: 14, color: AppColors.destructive)),
          )
        else ...[
          PopupMenuItem(
            value: 'report',
            child: Text('Report', style: sansFont(fontSize: 14)),
          ),
          if (authorUid.isNotEmpty)
            PopupMenuItem(
              value: 'block',
              child: Text(
                'Block $authorName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sansFont(fontSize: 14, color: AppColors.destructive),
              ),
            ),
        ],
      ],
    );
  }
}

// ---- Blocked members sheet --------------------------------------------------

Future<void> showBlockedUsersSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.card,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => const _BlockedUsersSheet(),
  );
}

class _BlockedUsersSheet extends StatefulWidget {
  const _BlockedUsersSheet();

  @override
  State<_BlockedUsersSheet> createState() => _BlockedUsersSheetState();
}

class _BlockedUsersSheetState extends State<_BlockedUsersSheet> {
  late Stream<List<BlockedUser>> _stream = CommunityService.watchBlockedUsers();
  final _busy = <String>{};

  Future<void> _unblock(BlockedUser user) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy.add(user.uid));
    try {
      await CommunityService.unblockUser(user.uid);
      _snack(messenger, 'Unblocked ${user.name}.');
    } catch (_) {
      _snack(messenger, "Couldn't unblock ${user.name}. Please try again.");
    } finally {
      if (mounted) setState(() => _busy.remove(user.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Blocked members', style: displayFont(fontSize: 20)),
            ),
            Flexible(
              child: StreamBuilder<List<BlockedUser>>(
                stream: _stream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _SheetMessage(
                      text: "Couldn't load your blocked list.",
                      actionLabel: 'Retry',
                      onAction: () => setState(() => _stream = CommunityService.watchBlockedUsers()),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final users = snapshot.data!;
                  if (users.isEmpty) {
                    return const _SheetMessage(text: "You haven't blocked anyone.");
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                    itemCount: users.length,
                    itemBuilder: (context, i) {
                      final u = users[i];
                      final busy = _busy.contains(u.uid);
                      return ListTile(
                        title: Text(
                          u.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sansFont(fontSize: 14),
                        ),
                        trailing: TextButton(
                          onPressed: busy ? null : () => _unblock(u),
                          child: busy
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : Text(
                                  'Unblock',
                                  style: sansFont(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
                                ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetMessage extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _SheetMessage({required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!, style: sansFont(fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
    );
  }
}

// ---- Shared states ------------------------------------------------------------

/// Friendly error block with a Retry button, for failed streams.
class CommunityErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const CommunityErrorState({
    super.key,
    this.message = "Couldn't load this right now. Check your connection and try again.",
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 8),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.cloudOff, size: 28, color: AppColors.mutedForeground),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(LucideIcons.refreshCw, size: 14),
              label: Text('Retry', style: sansFont(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

/// "No longer available" placeholder for a deleted community or post.
class CommunityUnavailableState extends StatelessWidget {
  final String message;
  const CommunityUnavailableState({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 8),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.archiveX, size: 28, color: AppColors.mutedForeground),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: sansFont(fontSize: 14, color: AppColors.mutedForeground),
            ),
          ],
        ),
      ),
    );
  }
}
