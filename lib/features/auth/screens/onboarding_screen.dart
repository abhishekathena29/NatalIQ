import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/features/auth/models/onboarding_info.dart';
import 'package:natal_iq/features/auth/services/auth_service.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/line_text_field.dart';

/// A short, three-step "get to know you" flow shown once right after sign up.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _totalSteps = 3;
  int _step = 0;
  final _nameController = TextEditingController();
  int _week = 12;
  bool _useDueDate = false;
  DateTime? _dueDate;
  bool? _firstPregnancy;
  bool _submitting = false;
  bool _retrying = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _canContinue => switch (_step) {
    0 => _nameController.text.trim().isNotEmpty,
    1 => !_useDueDate || _dueDate != null,
    2 => _firstPregnancy != null,
    _ => false,
  };

  Future<void> _next() async {
    if (!_canContinue) return;
    if (_step < _totalSteps - 1) {
      setState(() => _step += 1);
      return;
    }
    setState(() => _submitting = true);
    try {
      await AuthService.instance.completeOnboarding(
        OnboardingInfo(
          name: _nameController.text.trim(),
          pregnancyWeek: _useDueDate ? _weekForDueDate(_dueDate!) : _week,
          firstPregnancy: _firstPregnancy!,
          dueDate: _useDueDate ? _dueDate : OnboardingInfo.dueDateFromWeek(_week),
        ),
      );
    } on AuthException catch (e) {
      _showSnack(e.message);
    } catch (_) {
      _showSnack("Couldn't save your answers. Please try again.");
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  static int _weekForDueDate(DateTime due) => OnboardingInfo(name: '', pregnancyWeek: 1, firstPregnancy: true, dueDate: due).currentWeek;

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = today.subtract(const Duration(days: 14));
    final last = DateTime(today.year, today.month, today.day + 42 * 7);
    var initial = _dueDate ?? OnboardingInfo.dueDateFromWeek(_week);
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: 'Your due date',
    );
    if (picked != null && mounted) setState(() => _dueDate = picked);
  }

  Future<void> _logOut() async {
    try {
      await AuthService.instance.logOut();
    } catch (_) {
      _showSnack("Couldn't log out. Please try again.");
    }
  }

  Future<void> _retryProfile() async {
    setState(() => _retrying = true);
    try {
      await AuthService.instance.retryProfileLoad();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _retrying = false);
    if (AuthService.instance.profileLoadFailed) {
      _showSnack("Still couldn't load your profile. Check your connection.");
    }
  }

  void _back() {
    if (_step == 0) return;
    setState(() => _step -= 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: const BoxDecoration(gradient: appGradientWarm),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListenableBuilder(
                listenable: AuthService.instance,
                builder: (context, _) => AuthService.instance.profileLoadFailed ? _buildLoadFailed() : _buildForm(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadFailed() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.blush, shape: BoxShape.circle),
                child: const Icon(LucideIcons.cloudOff, size: 26, color: AppColors.blushForeground),
              ),
              const SizedBox(height: 20),
              Text("Couldn't load your profile", textAlign: TextAlign.center, style: displayFont(fontSize: 24, height: 1.25)),
              const SizedBox(height: 8),
              Text(
                'Check your internet connection and try again.',
                textAlign: TextAlign.center,
                style: sansFont(fontSize: 14, color: AppColors.mutedForeground, height: 1.5),
              ),
              const SizedBox(height: 28),
              _PrimaryButton(label: 'Retry', busy: _retrying, enabled: !_retrying, onTap: _retryProfile),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _retrying ? null : _logOut,
                child: Text(
                  'Use a different account',
                  style: sansFont(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_step > 0)
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _back,
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      border: Border.all(color: AppColors.border),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(LucideIcons.arrowLeft, size: 16),
                  ),
                )
              else
                const SizedBox(width: 36, height: 36),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 6,
                    color: AppColors.muted,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: (_step + 1) / _totalSteps,
                      child: Container(color: AppColors.primary),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Expanded(child: _buildStep()),
          _PrimaryButton(
            label: _step == _totalSteps - 1 ? "Let's begin" : 'Continue',
            busy: _submitting,
            enabled: _canContinue && !_submitting,
            onTap: _next,
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: _submitting ? null : _logOut,
              child: Text(
                'Log out / use a different account',
                textAlign: TextAlign.center,
                style: sansFont(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.mutedForeground),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return _StepScaffold(
          key: const ValueKey('name'),
          eyebrow: 'Step 1 of $_totalSteps',
          title: "What's your name?",
          subtitle: "We'll use this to greet you warmly.",
          child: LineTextField(
            label: 'Your name',
            controller: _nameController,
            hintText: 'e.g. Priya',
            textInputAction: TextInputAction.done,
            autofocus: true,
            onSubmitted: (_) => _next(),
            onChanged: (_) => setState(() {}),
          ),
        );
      case 1:
        return _StepScaffold(
          key: const ValueKey('week'),
          eyebrow: 'Step 2 of $_totalSteps',
          title: _useDueDate ? "When's your due date?" : 'How many weeks pregnant are you?',
          subtitle: _useDueDate
              ? 'Use the date your doctor gave you. You can change it later in Profile.'
              : 'A rough estimate is perfectly fine. You can change it later in Profile.',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _ChoiceButton(
                      label: 'Weeks',
                      compact: true,
                      selected: !_useDueDate,
                      onTap: () => setState(() => _useDueDate = false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ChoiceButton(
                      label: 'Due date',
                      compact: true,
                      selected: _useDueDate,
                      onTap: () => setState(() => _useDueDate = true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (!_useDueDate) ...[
                Text('Week $_week', style: displayFont(fontSize: 40)),
                const SizedBox(height: 8),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: AppColors.primary,
                    inactiveTrackColor: AppColors.muted,
                    thumbColor: AppColors.primary,
                    overlayColor: AppColors.primary.withValues(alpha: 0.15),
                  ),
                  child: Slider(
                    value: _week.toDouble(),
                    min: 1,
                    max: 40,
                    divisions: 39,
                    onChanged: (v) => setState(() => _week = v.round()),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Week 1', style: sansFont(fontSize: 11, color: AppColors.mutedForeground)),
                    Text('Week 40', style: sansFont(fontSize: 11, color: AppColors.mutedForeground)),
                  ],
                ),
              ] else ...[
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.x2l),
                  onTap: _pickDueDate,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(AppRadius.x2l),
                    ),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.calendarDays, size: 20, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _dueDate == null ? 'Pick your due date' : DateFormat('d MMMM yyyy').format(_dueDate!),
                            style: sansFont(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _dueDate == null ? AppColors.mutedForeground : AppColors.foreground,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
                      ],
                    ),
                  ),
                ),
                if (_dueDate != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    "That's about week ${_weekForDueDate(_dueDate!)}",
                    textAlign: TextAlign.center,
                    style: sansFont(fontSize: 14, color: AppColors.mutedForeground),
                  ),
                ],
              ],
            ],
          ),
        );
      default:
        return _StepScaffold(
          key: const ValueKey('first'),
          eyebrow: 'Step 3 of $_totalSteps',
          title: 'Is this your first pregnancy?',
          subtitle: 'This helps Aanya tailor guidance for you.',
          child: Row(
            children: [
              Expanded(
                child: _ChoiceButton(label: 'Yes', selected: _firstPregnancy == true, onTap: () => setState(() => _firstPregnancy = true)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ChoiceButton(label: 'No', selected: _firstPregnancy == false, onTap: () => setState(() => _firstPregnancy = false)),
              ),
            ],
          ),
        );
    }
  }
}

class _StepScaffold extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget child;

  const _StepScaffold({super.key, required this.eyebrow, required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow.toUpperCase(),
            style: sansFont(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary, letterSpacing: 1.1),
          ),
          const SizedBox(height: 8),
          Text(title, style: displayFont(fontSize: 26, height: 1.25)),
          const SizedBox(height: 6),
          Text(subtitle, style: sansFont(fontSize: 14, color: AppColors.mutedForeground, height: 1.5)),
          const SizedBox(height: 28),
          child,
        ],
      ),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  const _ChoiceButton({required this.label, required this.selected, required this.onTap, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.x2l),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: compact ? 12 : 18, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.card,
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
          borderRadius: BorderRadius.circular(AppRadius.x2l),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: sansFont(fontWeight: FontWeight.w700, color: selected ? AppColors.primaryForeground : AppColors.foreground),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;
  const _PrimaryButton({required this.label, required this.busy, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.x2l),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled || busy ? AppColors.primary : AppColors.muted,
            borderRadius: BorderRadius.circular(AppRadius.x2l),
          ),
          child: busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryForeground))
              : Text(
                  label,
                  style: sansFont(fontWeight: FontWeight.w700, color: enabled ? AppColors.primaryForeground : AppColors.mutedForeground),
                ),
        ),
      ),
    );
  }
}
