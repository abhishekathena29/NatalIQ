import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/auth/services/auth_service.dart';
import 'package:natal_iq/features/hospitals/widgets/maternity_contact_card.dart';
import 'package:natal_iq/features/learn/widgets/lesson_link_card.dart';

/// How quickly a "yes" should lead to contacting care.
enum _Urgency {
  /// Contact your maternity unit now.
  now,

  /// Speak to your midwife or GP within a day or so.
  soon,

  /// Common and usually manageable — worth reading about.
  info,
}

class _Question {
  final String id;
  final String q;
  final String? hint;
  final _Urgency urgency;

  /// Short label for the summary list.
  final String summary;

  /// Lessons to read if the answer is yes, as `moduleId/lessonId` paths.
  final List<String> learn;

  /// Only asked within this pregnancy-week range (inclusive).
  final int minWeek;
  final int maxWeek;

  const _Question(
    this.id,
    this.q, {
    required this.urgency,
    required this.summary,
    this.hint,
    this.learn = const [],
    this.minWeek = 0,
    this.maxWeek = 99,
  });
}

const _questions = [
  _Question('bleed', 'Any vaginal bleeding today?',
      urgency: _Urgency.now, summary: 'Vaginal bleeding', learn: ['conditions/conditions-7']),
  _Question('fluid', 'Any fluid leaking from your vagina — a trickle or a gush?',
      urgency: _Urgency.now, summary: 'Fluid leaking', learn: ['conditions/conditions-7']),
  _Question('pain', 'Severe or constant tummy pain?',
      urgency: _Urgency.now, summary: 'Severe tummy pain', learn: ['conditions/conditions-7']),
  _Question('contractions', 'Regular tightenings or period-like pains?',
      hint: 'Before 37 weeks this can be a sign of early labour.',
      urgency: _Urgency.now, summary: 'Regular tightenings', learn: ['conditions/conditions-7'], minWeek: 20, maxWeek: 36),
  _Question('movement', 'Have your baby’s movements slowed down, stopped, or changed from their usual pattern?',
      hint: 'From 24 weeks, also say yes if you haven’t felt your baby move yet.',
      urgency: _Urgency.now, summary: 'Baby’s movements changed', learn: ['conditions/conditions-7'], minWeek: 16),
  _Question('swell', 'Sudden swelling in your face, hands or feet?',
      urgency: _Urgency.now, summary: 'Sudden swelling', learn: ['conditions/conditions-1', 'conditions/conditions-6'], minWeek: 20),
  _Question('vision', 'A severe headache, blurred vision, or flashing lights?',
      urgency: _Urgency.now, summary: 'Headache or vision changes', learn: ['conditions/conditions-1', 'conditions/conditions-6']),
  _Question('fever', 'A high temperature, or feeling hot and shivery?',
      urgency: _Urgency.now, summary: 'High temperature', learn: ['conditions/conditions-5']),
  _Question('vomit', 'Being sick so often you can’t keep food or fluids down?',
      urgency: _Urgency.now, summary: 'Can’t keep fluids down', learn: ['conditions/conditions-4', 'nutrition/nutrition-11']),
  _Question('harm', 'Thoughts of harming yourself, or feeling you can’t go on?',
      urgency: _Urgency.now, summary: 'Thoughts of self-harm', learn: ['wellbeing/wellbeing-8']),
  _Question('itch', 'Intense itching, especially on your hands or feet?',
      urgency: _Urgency.soon, summary: 'Intense itching', minWeek: 20),
  _Question('urine', 'Pain or burning when you pee, or needing to go much more than usual?',
      urgency: _Urgency.soon, summary: 'Pain or burning when peeing', learn: ['conditions/conditions-5']),
  _Question('tired', 'Feeling very tired, breathless, or dizzy most days?',
      urgency: _Urgency.soon, summary: 'Very tired, breathless or dizzy', learn: ['conditions/conditions-3', 'nutrition/nutrition-3']),
  _Question('thirst', 'Very thirsty, peeing a lot, or a constantly dry mouth?',
      urgency: _Urgency.soon, summary: 'Very thirsty', learn: ['conditions/conditions-2', 'doctor-visits/doctor-visits-5']),
  _Question('low', 'Feeling low, anxious, or not enjoying things for two weeks or more?',
      urgency: _Urgency.soon, summary: 'Low mood or anxiety', learn: ['wellbeing/wellbeing-2', 'wellbeing/wellbeing-3']),
  _Question('nausea', 'Mild nausea or morning sickness?',
      urgency: _Urgency.info, summary: 'Mild nausea', learn: ['nutrition/nutrition-11', 'conditions/conditions-4']),
];

/// Lessons suggested when nothing was flagged, so the check still leads
/// somewhere useful.
const _generalReads = ['doctor-visits/doctor-visits-2', 'conditions/conditions-1', 'wellbeing/wellbeing-6'];

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final List<_Question> _asked = () {
    final week = AuthService.instance.onboarding?.currentWeek;
    if (week == null) return _questions;
    return _questions.where((q) => week >= q.minWeek && week <= q.maxWeek).toList();
  }();

  int _i = 0;
  final Map<String, bool> _answers = {};
  bool _done = false;

  void _answer(bool yes) {
    setState(() {
      _answers[_asked[_i].id] = yes;
      // A "yes" to self-harm skips straight to the urgent/crisis result.
      if (yes && _asked[_i].id == 'harm') {
        _done = true;
      } else if (_i + 1 >= _asked.length) {
        _done = true;
      } else {
        _i += 1;
      }
    });
  }

  void _back() {
    if (_i > 0) setState(() => _i -= 1);
  }

  void _restart() {
    setState(() {
      _answers.clear();
      _i = 0;
      _done = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return _buildSummary(context);

    final q = _asked[_i];
    return MobileShell(
      title: 'Symptom check',
      subtitle: 'Question ${_i + 1} of ${_asked.length}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 6,
                color: AppColors.muted,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (_i + 1) / _asked.length,
                  child: Container(color: AppColors.primary),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppRadius.x3l),
                boxShadow: const [BoxShadow(color: AppColors.shadowCard, blurRadius: 12, offset: Offset(0, 2))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TODAY OR RECENTLY',
                    style: sansFont(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary, letterSpacing: 1.1),
                  ),
                  const SizedBox(height: 10),
                  Text(q.q, style: displayFont(fontSize: 22, height: 1.3)),
                  if (q.hint != null) ...[
                    const SizedBox(height: 8),
                    Text(q.hint!, style: sansFont(fontSize: 12, color: AppColors.mutedForeground, height: 1.4)),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.x2l),
                          onTap: () => _answer(false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              border: Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.circular(AppRadius.x2l),
                            ),
                            child: Text('No', style: sansFont(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.x2l),
                          onTap: () => _answer(true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(AppRadius.x2l),
                            ),
                            child: Text('Yes', style: sansFont(fontWeight: FontWeight.w700, color: AppColors.primaryForeground)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_i > 0)
              Center(
                child: TextButton.icon(
                  onPressed: _back,
                  icon: const Icon(LucideIcons.arrowLeft, size: 14, color: AppColors.mutedForeground),
                  label: Text('Previous question', style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.mutedForeground)),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              "This tool doesn't diagnose. It only nudges you toward care. If something feels wrong, trust that and contact your maternity unit.",
              textAlign: TextAlign.center,
              style: sansFont(fontSize: 11, color: AppColors.mutedForeground, height: 1.4),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(BuildContext context) {
    final yes = _asked.where((q) => _answers[q.id] ?? false).toList();
    final now = yes.where((q) => q.urgency == _Urgency.now).toList();
    final soon = yes.where((q) => q.urgency == _Urgency.soon).toList();
    final selfHarm = yes.any((q) => q.id == 'harm');
    final reads = <String>{for (final q in yes) ...q.learn};
    if (reads.isEmpty) reads.addAll(_generalReads);

    final (title, body, tone) = now.isNotEmpty
        ? (
            'Contact your maternity unit now',
            'Some of your answers are signs that should be checked by a midwife or maternity unit today — don’t wait for your next appointment. This tool is not a diagnosis.',
            _SummaryTone.urgent,
          )
        : soon.isNotEmpty
            ? (
                'Speak to your midwife or GP soon',
                'Nothing you mentioned needs emergency care on its own, but it’s worth calling your midwife or GP within a day or so. If anything gets worse, contact them sooner.',
                _SummaryTone.soon,
              )
            : (
                'Nothing urgent in your answers',
                "Your answers don't show urgent signs today. Keep noticing how you feel, and reach out if anything changes.",
                _SummaryTone.calm,
              );

    return MobileShell(
      title: 'Your gentle summary',
      subtitle: 'Not a diagnosis',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: tone.background,
                border: Border.all(color: tone.border),
                borderRadius: BorderRadius.circular(AppRadius.x3l),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(tone.icon, size: 20, color: tone.foreground),
                      const SizedBox(width: 8),
                      Expanded(child: Text(title, style: displayFont(fontSize: 18))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(body, style: sansFont(fontSize: 14, color: AppColors.foreground.withValues(alpha: 0.8), height: 1.5)),
                  if (now.isNotEmpty || soon.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (final q in [...now, ...soon])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '•  ${q.summary}${q.urgency == _Urgency.now ? '' : ' — call within a day or so'}',
                          style: sansFont(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            if (selfHarm) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.blush.withValues(alpha: 0.5),
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(AppRadius.x2l),
                ),
                child: Text(
                  'You don’t have to carry this alone. Please tell your midwife, GP, or someone you trust today. '
                  'If you feel you might act on these thoughts, call your local emergency number now.',
                  style: sansFont(fontSize: 13, height: 1.5, color: AppColors.blushForeground),
                ),
              ),
            ],
            if (now.isNotEmpty) ...[
              const SizedBox(height: 12),
              const MaternityContactCard(
                message: 'Call your midwife or maternity unit now. If it feels like an emergency, call your local emergency number.',
              ),
            ],
            const SizedBox(height: 20),
            SectionLabel(yes.isEmpty ? 'Good to read' : 'Learn more about what you mentioned',
                padding: const EdgeInsets.only(bottom: 8)),
            for (final path in reads.take(5)) LessonLinkCard(path: path),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.x2l),
                    onTap: () => context.push('/hospitals'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadius.x2l),
                      ),
                      child: Text('Find care nearby', style: sansFont(fontWeight: FontWeight.w700, color: AppColors.primaryForeground)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.x2l),
                  onTap: _restart,
                  child: Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(AppRadius.x2l),
                    ),
                    child: const Icon(LucideIcons.rotateCcw, size: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

enum _SummaryTone {
  urgent,
  soon,
  calm;

  Color get background => switch (this) {
        urgent => AppColors.destructive.withValues(alpha: 0.1),
        soon => AppColors.peach.withValues(alpha: 0.5),
        calm => AppColors.sage.withValues(alpha: 0.4),
      };

  Color get border => switch (this) {
        urgent => AppColors.destructive.withValues(alpha: 0.4),
        soon => AppColors.peach,
        calm => AppColors.sage,
      };

  Color get foreground => switch (this) {
        urgent => AppColors.destructive,
        soon => AppColors.peachForeground,
        calm => AppColors.sageForeground,
      };

  IconData get icon => switch (this) {
        urgent => LucideIcons.circleAlert,
        soon => LucideIcons.phone,
        calm => LucideIcons.circleCheckBig,
      };
}
