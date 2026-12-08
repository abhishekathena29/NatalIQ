import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/features/auth/models/onboarding_info.dart';
import 'package:natal_iq/features/auth/services/auth_service.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: AuthService.instance, builder: (context, _) => _build(context));
  }

  Future<void> _editDueDate(BuildContext context) async {
    final onboarding = AuthService.instance.onboarding;
    if (onboarding == null) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.x2l))),
      builder: (_) => _EditDueDateSheet(initial: onboarding),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Due date updated.')));
    }
  }

  Widget _build(BuildContext context) {
    final auth = AuthService.instance;
    final onboarding = auth.onboarding;
    final name = onboarding?.name ?? 'You';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'Y';

    return MobileShell(
      title: 'Profile',
      subtitle: 'Your account details',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCard(
              withShadow: true,
              child: Row(
                children: [
                  InitialAvatar(letter: initial, tone: AppTone.blush, size: 56),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: displayFont(fontSize: 20)),
                        const SizedBox(height: 2),
                        Text(
                          auth.email ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SectionLabel('Pregnancy', padding: const EdgeInsets.only(bottom: 8)),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppRadius.x2l),
              ),
              child: Column(
                children: [
                  _InfoRow(
                    icon: LucideIcons.calendarHeart,
                    label: 'Current week',
                    value: onboarding != null ? 'Week ${onboarding.currentWeek}' : '—',
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  _InfoRow(
                    icon: LucideIcons.calendarDays,
                    label: 'Due date',
                    value: onboarding != null ? DateFormat('d MMM yyyy').format(onboarding.dueDate) : '—',
                    onTap: onboarding != null ? () => _editDueDate(context) : null,
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  _InfoRow(
                    icon: LucideIcons.sparkles,
                    label: 'First pregnancy',
                    value: onboarding == null ? '—' : (onboarding.firstPregnancy ? 'Yes' : 'No'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  const _InfoRow({required this.icon, required this.label, required this.value, this.onTap});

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
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
              ),
            ),
            if (onTap != null) ...[const SizedBox(width: 4), const Icon(LucideIcons.pencil, size: 14, color: AppColors.mutedForeground)],
          ],
        ),
      ),
    );
  }
}

/// Lets the user correct their dating either by current week or by the due
/// date their doctor gave them.
class _EditDueDateSheet extends StatefulWidget {
  final OnboardingInfo initial;
  const _EditDueDateSheet({required this.initial});

  @override
  State<_EditDueDateSheet> createState() => _EditDueDateSheetState();
}

class _EditDueDateSheetState extends State<_EditDueDateSheet> {
  late DateTime _dueDate = widget.initial.dueDate;
  bool _byWeek = false;
  bool _saving = false;
  String? _error;

  int get _week => OnboardingInfo(name: '', pregnancyWeek: 1, firstPregnancy: true, dueDate: _dueDate).currentWeek;

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  DateTime get _first => _today.subtract(const Duration(days: 14));
  DateTime get _last => DateTime(_today.year, _today.month, _today.day + 42 * 7);

  Future<void> _pickDate() async {
    var initial = _dueDate;
    if (initial.isBefore(_first)) initial = _first;
    if (initial.isAfter(_last)) initial = _last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _first,
      lastDate: _last,
      helpText: 'Your due date',
    );
    if (picked != null && mounted) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await AuthService.instance.updateDueDate(_dueDate);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on AuthException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail("Couldn't save your due date. Please try again.");
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final week = _week.clamp(1, 40);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Update your dates', style: displayFont(fontSize: 20)),
              const SizedBox(height: 4),
              Text(
                'Your week updates automatically from your due date.',
                style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.4),
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Due date')),
                  ButtonSegment(value: true, label: Text('Week')),
                ],
                selected: {_byWeek},
                showSelectedIcon: false,
                onSelectionChanged: (v) => setState(() => _byWeek = v.first),
              ),
              const SizedBox(height: 20),
              if (_byWeek) ...[
                Text('Week $week', textAlign: TextAlign.center, style: displayFont(fontSize: 32)),
                Slider(
                  value: week.toDouble(),
                  min: 1,
                  max: 40,
                  divisions: 39,
                  activeColor: AppColors.primary,
                  inactiveColor: AppColors.muted,
                  onChanged: (v) => setState(() => _dueDate = OnboardingInfo.dueDateFromWeek(v.round())),
                ),
              ] else
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(LucideIcons.calendarDays, size: 18),
                  label: Text(DateFormat('d MMMM yyyy').format(_dueDate), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              const SizedBox(height: 8),
              Text(
                'Due ${DateFormat('d MMM yyyy').format(_dueDate)} · week $_week',
                textAlign: TextAlign.center,
                style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: sansFont(fontSize: 13, color: AppColors.destructive),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(vertical: 14)),
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryForeground),
                      )
                    : Text(
                        'Save',
                        style: sansFont(fontWeight: FontWeight.w700, color: AppColors.primaryForeground),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
