import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/services/external_links.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/learn/data/exercises_data.dart';
import 'package:natal_iq/features/learn/models/exercise.dart';
import 'package:natal_iq/features/learn/widgets/video_card.dart';

/// "Move & Recover": gentle prenatal and postnatal exercises, each opening a
/// guided step-by-step practice, plus the featured NHS videos for the phase.
class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key});

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  ExercisePhase _phase = ExercisePhase.prenatal;

  @override
  Widget build(BuildContext context) {
    final exercises = kExercises.where((e) => e.phase == _phase).toList();
    final playlist = (_phase == ExercisePhase.prenatal ? kPregnancyPlaylist : kPostnatalPlaylist)
        .map(videoById)
        .whereType<ExerciseVideo>()
        .toList();

    return MobileShell(
      title: 'Move & recover',
      subtitle: 'Gentle movement, at your own pace',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.sage.withValues(alpha: 0.4),
                border: Border.all(color: AppColors.sage),
                borderRadius: BorderRadius.circular(AppRadius.x2l),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(LucideIcons.shieldCheck, size: 16, color: AppColors.sageForeground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(kExerciseSafetyNote, style: sansFont(fontSize: 12, color: AppColors.sageForeground, height: 1.4)),
                  ),
                ],
              ),
            ),
            _PhaseToggle(phase: _phase, onChanged: (p) => setState(() => _phase = p)),
            const SizedBox(height: 16),
            for (final exercise in exercises)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  onTap: () => context.push('/learn/exercises/${exercise.id}'),
                  child: Row(
                    children: [
                      ToneIconTile(icon: exercise.icon, tone: _phase == ExercisePhase.prenatal ? AppTone.sage : AppTone.blush),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(exercise.title, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(
                              exercise.summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: sansFont(fontSize: 11, color: AppColors.mutedForeground),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(child: SectionLabel('Watch & follow along')),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => context.push('/videos'),
                  child: Text('All videos', style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final video in playlist)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: VideoCard(video: video)),
            const SizedBox(height: 12),
            SectionLabel('Need more support?', padding: const EdgeInsets.only(bottom: 8)),
            _SupportRow(
              icon: LucideIcons.activity,
              label: 'Find pelvic-health physiotherapy',
              onTap: () => ExternalLinks.mapsSearch(context, 'pelvic health physiotherapist near me'),
            ),
            _SupportRow(
              icon: LucideIcons.hospital,
              label: 'Find nearby maternity care',
              onTap: () => context.push('/hospitals'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhaseToggle extends StatelessWidget {
  final ExercisePhase phase;
  final ValueChanged<ExercisePhase> onChanged;
  const _PhaseToggle({required this.phase, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget tab(ExercisePhase value, String label) {
      final selected = phase == value;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.card : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              boxShadow: selected ? const [BoxShadow(color: AppColors.shadowCard, blurRadius: 8, offset: Offset(0, 2))] : null,
            ),
            child: Text(
              label,
              style: sansFont(fontSize: 13, fontWeight: FontWeight.w700, color: selected ? AppColors.foreground : AppColors.mutedForeground),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(999)),
      child: Row(children: [tab(ExercisePhase.prenatal, 'Pregnancy'), tab(ExercisePhase.postnatal, 'After birth')]),
    );
  }
}

class _SupportRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SupportRow({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: [
            ToneIconTile(icon: icon, tone: AppTone.peach, size: 36, iconSize: 16),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700))),
            const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
          ],
        ),
      ),
    );
  }
}
