import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/services/external_links.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';

/// Contact options shown instead of an exercise when the user has pain or a
/// concern ("Stop / get support", "I have pain or a concern").
Future<void> showExerciseSupportSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (sheetContext) {
      Widget option(IconData icon, String label, String note, VoidCallback onTap) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: () {
                Navigator.pop(sheetContext);
                onTap();
              },
              child: Row(
                children: [
                  ToneIconTile(icon: icon, tone: AppTone.sage, size: 40, iconSize: 18),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                        Text(note, style: sansFont(fontSize: 12, color: AppColors.mutedForeground)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
                ],
              ),
            ),
          );

      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Let's get you support", style: displayFont(fontSize: 20)),
            const SizedBox(height: 6),
            Text(
              'Stop the exercise. If you have bleeding, fluid loss, chest pain, severe pain, or contractions, contact your maternity unit or emergency services now.',
              style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.5),
            ),
            const SizedBox(height: 16),
            option(LucideIcons.phoneCall, 'Contact your maternity unit', 'Your saved unit, or find one nearby',
                () => context.push('/hospitals')),
            option(LucideIcons.activity, 'Find pelvic-health physiotherapy', 'Opens Google Maps',
                () => ExternalLinks.mapsSearch(context, 'pelvic health physiotherapist near me')),
          ],
        ),
      );
    },
  );
}
