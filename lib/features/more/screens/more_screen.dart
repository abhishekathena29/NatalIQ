import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/services/external_links.dart';
import 'package:natal_iq/core/widgets/line_text_field.dart';
import 'package:natal_iq/router/nav_helpers.dart';
import 'package:natal_iq/features/auth/services/auth_service.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  static const _groups = [
    (
      label: 'Care',
      items: [
        (path: '/hospitals', label: 'Hospitals & care', icon: LucideIcons.hospital),
        (path: '/quiz', label: 'Symptom checker', icon: LucideIcons.clipboardList),
        (path: '/reminders', label: 'Reminders', icon: LucideIcons.bell),
      ],
    ),
    (
      label: 'Support',
      items: [
        (path: '/journal', label: 'Journal', icon: LucideIcons.bookHeart),
        (path: '/community', label: 'Community', icon: LucideIcons.users),
        (path: '/caregiver', label: 'Caregiver mode', icon: LucideIcons.handHeart),
        (path: '/videos', label: 'Videos & yoga', icon: LucideIcons.video),
      ],
    ),
  ];

  Future<void> _confirmLogOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Log out?', style: displayFont(fontSize: 18)),
        content: Text(
          "You'll need to log in again to access your account.",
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
              'Log out',
              style: sansFont(fontWeight: FontWeight.w700, color: AppColors.destructive),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await AuthService.instance.logOut();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't log out. Please try again.")));
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Delete your account?', style: displayFont(fontSize: 18)),
        content: SingleChildScrollView(
          child: Text(
            'This permanently deletes your Natal IQ account and cannot be undone:\n\n'
            '• Your profile and pregnancy details\n'
            '• Your community posts, comments, likes and memberships\n'
            '• Journal, chats, reminders and other data on this device\n\n'
            "You'll need your password to confirm.",
            style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.45),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: sansFont(fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Continue',
              style: sansFont(fontWeight: FontWeight.w700, color: AppColors.destructive),
            ),
          ),
        ],
      ),
    );
    if (proceed != true || !context.mounted) return;
    // The password dialog runs the whole deletion and only closes on success
    // (the auth state change then routes to /login) or cancel.
    await showDialog<void>(context: context, barrierDismissible: false, builder: (_) => const _DeleteAccountDialog());
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    final name = auth.onboarding?.name.trim().isNotEmpty == true ? auth.onboarding!.name.trim() : 'You';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'Y';

    return MobileShell(
      title: 'More',
      subtitle: 'Everything Aanya can do',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCard(
              withShadow: true,
              onTap: () => context.push('/profile'),
              child: Row(
                children: [
                  InitialAvatar(letter: initial, tone: AppTone.blush, size: 48),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: sansFont(fontSize: 15, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(auth.email ?? '', style: sansFont(fontSize: 12, color: AppColors.mutedForeground)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
                ],
              ),
            ),
            const SizedBox(height: 20),
            for (final g in _groups) ...[
              SectionLabel(g.label, padding: const EdgeInsets.only(bottom: 8)),
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(AppRadius.x2l),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < g.items.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.border),
                      _MoreRow(icon: g.items[i].icon, label: g.items[i].label, onTap: () => navigateTo(context, g.items[i].path)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
            SectionLabel('Preferences', padding: const EdgeInsets.only(bottom: 8)),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppRadius.x2l),
              ),
              child: Column(
                children: [
                  const _PreferenceRow(icon: LucideIcons.globe, label: 'Language', hint: 'English'),
                  const Divider(height: 1, color: AppColors.border),
                  _PreferenceRow(
                    icon: LucideIcons.shieldCheck,
                    label: 'Privacy policy',
                    hint: 'How your data is used',
                    onTap: () => ExternalLinks.open(context, ExternalLinks.privacyPolicyUrl),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  const _PreferenceRow(icon: LucideIcons.info, label: 'About Aanya', hint: 'Guidance, not diagnosis'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SectionLabel('Account', padding: const EdgeInsets.only(bottom: 8)),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppRadius.x2l),
              ),
              child: Column(
                children: [
                  _AccountRow(icon: LucideIcons.logOut, label: 'Log out', onTap: () => _confirmLogOut(context)),
                  const Divider(height: 1, color: AppColors.border),
                  _AccountRow(icon: LucideIcons.trash2, label: 'Delete account', onTap: () => _deleteAccount(context)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Aanya offers general information. For medical decisions, always consult your doctor or ASHA worker.',
                textAlign: TextAlign.center,
                style: sansFont(fontSize: 11, color: AppColors.mutedForeground, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MoreRow({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            ToneIconTile(icon: icon, tone: AppTone.peach, size: 36, iconSize: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
            const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
          ],
        ),
      ),
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final VoidCallback? onTap;
  const _PreferenceRow({required this.icon, required this.label, required this.hint, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            ToneIconTile(icon: icon, tone: AppTone.sage, size: 36, iconSize: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: sansFont(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: sansFont(fontSize: 12, color: AppColors.mutedForeground),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(LucideIcons.externalLink, size: 14, color: AppColors.mutedForeground),
            ],
          ],
        ),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _AccountRow({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            ToneIconTile(icon: icon, tone: AppTone.blush, size: 36, iconSize: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: sansFont(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.destructive),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for the password, then runs the deletion with progress. Stays open
/// with a friendly error on failure; never leaves a spinner stuck.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();
  bool _obscure = true;
  bool _deleting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final password = _controller.text;
    if (password.isEmpty) {
      setState(() => _error = 'Enter your password');
      return;
    }
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await AuthService.instance.deleteAccount(password);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(const SnackBar(content: Text('Your account has been deleted.')));
    } on AuthException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Something went wrong. Please try again.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _deleting = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_deleting,
      child: AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Confirm with your password', style: displayFont(fontSize: 18)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (AuthService.instance.email != null)
                Text(
                  AuthService.instance.email!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
                ),
              const SizedBox(height: 12),
              LineTextField(
                label: 'Password',
                controller: _controller,
                hintText: 'Enter your password',
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                errorText: _error,
                onSubmitted: (_) => _deleting ? null : _delete(),
                suffix: IconButton(
                  icon: Icon(_obscure ? LucideIcons.eye : LucideIcons.eyeOff, size: 18, color: AppColors.mutedForeground),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              if (_deleting) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Deleting your account…', style: sansFont(fontSize: 13, color: AppColors.mutedForeground)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _deleting ? null : () => Navigator.pop(context),
            child: Text('Cancel', style: sansFont(fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: _deleting ? null : _delete,
            child: Text(
              'Delete forever',
              style: sansFont(fontWeight: FontWeight.w700, color: _deleting ? AppColors.mutedForeground : AppColors.destructive),
            ),
          ),
        ],
      ),
    );
  }
}
