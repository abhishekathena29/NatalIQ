import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/community/models/community.dart';
import 'package:natal_iq/features/community/services/community_service.dart';
import 'package:natal_iq/features/community/widgets/moderation.dart';

class CreatePostScreen extends StatefulWidget {
  final String communityId;
  const CreatePostScreen({super.key, required this.communityId});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;
  late final Stream<Community?> _community = CommunityService.watchCommunity(widget.communityId);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      if (!await ensureGuidelinesAccepted(context)) {
        if (mounted) setState(() => _submitting = false);
        return;
      }
      await CommunityService.createPost(communityId: widget.communityId, body: body);
      if (!mounted) return;
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = "Couldn't post right now. Please try again.";
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Community?>(
      stream: _community,
      builder: (context, snapshot) {
        final community = snapshot.data;
        final missing =
            snapshot.connectionState == ConnectionState.active && !snapshot.hasError && community == null;
        if (missing) {
          return const MobileShell(
            title: 'New post',
            child: CommunityUnavailableState(message: 'This community is no longer available.'),
          );
        }
        return MobileShell(
          title: 'New post',
          subtitle: community != null ? 'Posting in ${community.name}' : 'Share with the community',
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(AppRadius.x2l),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    minLines: 5,
                    maxLines: 10,
                    maxLength: kMaxPostLength,
                    style: sansFont(fontSize: 14),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      counterStyle: sansFont(fontSize: 11, color: AppColors.mutedForeground),
                      hintText: "What's on your mind? Ask a question or share an update…",
                      hintStyle: sansFont(fontSize: 14, color: AppColors.mutedForeground),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: sansFont(fontSize: 12, color: AppColors.destructive)),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.primaryForeground,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.x2l)),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryForeground),
                          )
                        : Text('Post', style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
