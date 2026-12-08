import 'package:flutter/material.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/features/community/services/community_service.dart';

/// Small Join / Joined toggle button backed by
/// [CommunityService.watchIsMember]/[CommunityService.toggleMembership].
/// Tapping "Joined" asks before leaving, so a stray tap can't drop you out.
class JoinButton extends StatefulWidget {
  final String communityId;
  final String? communityName;
  const JoinButton({super.key, required this.communityId, this.communityName});

  @override
  State<JoinButton> createState() => _JoinButtonState();
}

class _JoinButtonState extends State<JoinButton> {
  bool _busy = false;

  Future<void> _toggle({required bool joined}) async {
    if (_busy) return;
    if (joined && !await confirmLeaveCommunity(context, widget.communityName)) return;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await CommunityService.toggleMembership(widget.communityId);
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              joined ? "Couldn't leave right now. Please try again." : "Couldn't join right now. Please try again.",
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: CommunityService.watchIsMember(widget.communityId),
      builder: (context, snapshot) {
        final joined = snapshot.data ?? false;
        // minHeight (not a fixed height) so the label can grow with the
        // system text scale instead of clipping.
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: joined
              ? OutlinedButton(
                  onPressed: _busy ? null : () => _toggle(joined: true),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  child: Text(
                    'Joined',
                    style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.foreground),
                  ),
                )
              : ElevatedButton(
                  onPressed: _busy ? null : () => _toggle(joined: false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.primaryForeground,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  child: Text('Join', style: sansFont(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
        );
      },
    );
  }
}

/// "Leave {name}?" confirmation. Returns true if the user confirmed.
Future<bool> confirmLeaveCommunity(BuildContext context, String? name) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(name == null ? 'Leave this community?' : 'Leave $name?', style: displayFont(fontSize: 18)),
      content: Text(
        "You'll stop being a member. You can join again any time.",
        style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('Cancel', style: sansFont(fontWeight: FontWeight.w700)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            'Leave',
            style: sansFont(fontWeight: FontWeight.w700, color: AppColors.destructive),
          ),
        ),
      ],
    ),
  );
  return confirmed == true;
}
