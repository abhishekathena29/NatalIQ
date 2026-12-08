import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';

/// Friendly placeholder for a link that no longer resolves (an old lesson,
/// module or exercise id), with a way back instead of an empty page.
class NotFoundView extends StatelessWidget {
  final String title;
  final String message;

  /// Where to go if there's nothing to pop back to (e.g. opened from a link).
  final String fallbackLocation;

  const NotFoundView({
    super.key,
    this.title = 'Not found',
    this.message = "We couldn't find this page. It may have moved or been removed.",
    this.fallbackLocation = '/learn',
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.searchX, size: 40, color: AppColors.mutedForeground),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: displayFont(fontSize: 18)),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.4),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(fallbackLocation);
                }
              },
              child: Text('Go back', style: sansFont(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small centred spinner for content that is still loading.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
  }
}
