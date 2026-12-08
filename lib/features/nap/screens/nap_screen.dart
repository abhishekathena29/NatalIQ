import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/services/local_notifications.dart';
import 'package:natal_iq/features/nap/models/nap_session.dart';
import 'package:natal_iq/features/nap/services/nap_storage.dart';
import 'package:natal_iq/features/nap/services/nap_timer_service.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';

const _labelSuggestions = ['Post-care nap', 'Post-work nap', 'Afternoon rest', 'Power nap'];

/// Countdown lengths offered as chips; null means an open-ended nap.
const _durationPresets = <int?>[null, 10, 15, 20, 30, 45, 60];

class NapScreen extends StatefulWidget {
  const NapScreen({super.key});

  @override
  State<NapScreen> createState() => _NapScreenState();
}

class _NapScreenState extends State<NapScreen> with WidgetsBindingObserver {
  final _timer = NapTimerService.instance;
  final _labelController = TextEditingController();
  Timer? _ticker;
  List<NapSession>? _history;
  int? _targetMinutes = 20;
  bool _exactAlarmsAllowed = true;

  @override
  void initState() {
    super.initState();
    _timer.addListener(_onTimerChanged);
    _labelController.addListener(_onLabelChanged);
    WidgetsBinding.instance.addObserver(this);
    _loadHistory();
    _syncTicker();
    _checkExactAlarms();
  }

  @override
  void dispose() {
    _timer.removeListener(_onTimerChanged);
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _labelController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Returning from the "Alarms & reminders" settings page.
    if (state == AppLifecycleState.resumed) _checkExactAlarms();
  }

  String _lastLabel = '';
  void _onLabelChanged() {
    if (_labelController.text == _lastLabel) return;
    _lastLabel = _labelController.text;
    if (mounted) setState(() {});
  }

  void _onTimerChanged() {
    if (!mounted) return;
    setState(() {});
    _syncTicker();
    _loadHistory();
  }

  void _syncTicker() {
    final shouldTick = _timer.isRunning;
    if (shouldTick && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!shouldTick && _ticker != null) {
      _ticker!.cancel();
      _ticker = null;
    }
  }

  Future<void> _checkExactAlarms() async {
    final allowed = await LocalNotifications.instance.canScheduleExact();
    if (!mounted) return;
    final newlyAllowed = allowed && !_exactAlarmsAllowed;
    setState(() => _exactAlarmsAllowed = allowed);
    // The running nap's alarm was scheduled inexact; re-schedule it as exact.
    if (newlyAllowed) unawaited(_timer.rescheduleAlarm());
  }

  Future<void> _allowExactAlarms() async {
    await LocalNotifications.instance.requestExactAlarms();
    await _checkExactAlarms();
  }

  Future<void> _loadHistory() async {
    final sessions = await NapStorage.loadSessions();
    if (!mounted) return;
    setState(() => _history = sessions);
  }

  Future<void> _delete(NapSession session) async {
    try {
      await NapStorage.deleteSession(session.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't delete that nap. Please try again.")),
        );
      }
    }
    _loadHistory();
  }

  Future<void> _start() async {
    FocusScope.of(context).unfocus();
    await _timer.start(
      label: _labelController.text,
      target: _targetMinutes == null ? null : Duration(minutes: _targetMinutes!),
    );
    if (!mounted) return;
    _labelController.clear();
  }

  Future<void> _pickCustomDuration() async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) => _CustomDurationDialog(initialMinutes: _targetMinutes),
    );
    if (minutes != null && mounted) setState(() => _targetMinutes = minutes);
  }

  static String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  static String _minutesLabel(Duration d) {
    final m = d.inMinutes;
    if (m < 60) return '$m min';
    return m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${m % 60} min';
  }

  @override
  Widget build(BuildContext context) {
    final isRunning = _timer.isRunning;

    return MobileShell(
      title: 'Nap timer',
      subtitle: isRunning ? 'Currently napping' : 'Name it, set a length, rest',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCard(
              withShadow: true,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: isRunning ? _buildRunning() : _buildSetup(),
            ),
            if (!_exactAlarmsAllowed) ...[
              const SizedBox(height: 12),
              _ExactAlarmHint(onAllow: _allowExactAlarms),
            ],
            const SizedBox(height: 24),
            SectionLabel('Nap history', padding: const EdgeInsets.only(bottom: 12)),
            ..._buildHistory(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSetup() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: _MoonBadge(active: false)),
        const SizedBox(height: 20),
        SectionLabel('Name this nap (optional)', padding: const EdgeInsets.only(bottom: 6)),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppRadius.x2l),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _labelController,
            maxLength: 30,
            textCapitalization: TextCapitalization.sentences,
            style: sansFont(fontSize: 14),
            decoration: InputDecoration(
              border: InputBorder.none,
              counterText: '',
              hintText: 'e.g. Post-work nap',
              hintStyle: sansFont(fontSize: 14, color: AppColors.mutedForeground),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in _labelSuggestions)
              _Chip(
                label: s,
                selected: _labelController.text.trim() == s,
                onTap: () => setState(() => _labelController.text = s),
              ),
          ],
        ),
        const SizedBox(height: 20),
        SectionLabel('Wake me after', padding: const EdgeInsets.only(bottom: 8)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in _durationPresets)
              _Chip(
                label: m == null ? 'No alarm' : '$m min',
                selected: _targetMinutes == m,
                onTap: () => setState(() => _targetMinutes = m),
              ),
            _Chip(
              label: _targetMinutes != null && !_durationPresets.contains(_targetMinutes) ? '$_targetMinutes min' : 'Custom…',
              selected: _targetMinutes != null && !_durationPresets.contains(_targetMinutes),
              onTap: _pickCustomDuration,
            ),
          ],
        ),
        const SizedBox(height: 24),
        _PrimaryButton(
          label: _targetMinutes == null ? 'Start nap' : 'Start $_targetMinutes-minute nap',
          color: AppColors.primary,
          onTap: _start,
        ),
      ],
    );
  }

  Widget _buildRunning() {
    final nap = _timer.running!;
    final remaining = _timer.remaining;
    final countdown = remaining != null;
    final timeUp = countdown && remaining == Duration.zero;

    return Column(
      children: [
        _MoonBadge(active: true),
        const SizedBox(height: 16),
        Text(nap.displayName, textAlign: TextAlign.center, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          timeUp ? "Time's up" : _formatDuration(countdown ? remaining : _timer.elapsed),
          textAlign: TextAlign.center,
          style: displayFont(fontSize: 44, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          countdown
              ? 'Alarm at ${DateFormat('h:mm a').format(nap.alarmAt!)} · ${_minutesLabel(nap.target!)} nap'
              : 'Since ${DateFormat('h:mm a').format(nap.startTime)}',
          textAlign: TextAlign.center,
          style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
        ),
        if (countdown) ...[
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: 1 - remaining.inSeconds / nap.target!.inSeconds,
              minHeight: 6,
              backgroundColor: AppColors.muted,
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          'You can close the app — stop the nap from the notification.',
          textAlign: TextAlign.center,
          style: sansFont(fontSize: 11, color: AppColors.mutedForeground),
        ),
        const SizedBox(height: 20),
        _PrimaryButton(
          label: timeUp ? "I'm awake" : 'Stop nap',
          color: timeUp ? AppColors.primary : AppColors.destructive,
          onTap: _timer.stop,
        ),
      ],
    );
  }

  List<Widget> _buildHistory() {
    if (_history == null) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
        ),
      ];
    }
    if (_history!.isEmpty) {
      return [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 32),
          alignment: Alignment.center,
          child: Text(
            'No naps logged yet — start the timer above.',
            textAlign: TextAlign.center,
            style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
          ),
        ),
      ];
    }
    return _history!
        .map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Dismissible(
                key: ValueKey(s.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) async {
                  await _delete(s);
                  return false;
                },
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: AppColors.destructive.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.x2l),
                  ),
                  child: const Icon(LucideIcons.trash2, color: AppColors.destructive, size: 18),
                ),
                child: AppCard(
                  child: Row(
                    children: [
                      const ToneIconTile(icon: LucideIcons.moon, tone: AppTone.sage),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.displayName, style: sansFont(fontSize: 13, fontWeight: FontWeight.w700)),
                            Text(
                              '${DateFormat('MMM d, h:mm a').format(s.startTime)} · ${_formatDuration(s.duration)}'
                              '${s.target != null ? ' (planned ${_minutesLabel(s.target!)})' : ''}',
                              style: sansFont(fontSize: 12, color: AppColors.mutedForeground),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ))
        .toList();
  }
}

class _MoonBadge extends StatelessWidget {
  final bool active;
  const _MoonBadge({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: active ? AppColors.sage : AppColors.blush, shape: BoxShape.circle),
      child: Icon(LucideIcons.moon, size: 32, color: active ? AppColors.sageForeground : AppColors.blushForeground),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.background,
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: selected ? AppColors.primaryForeground : AppColors.foreground),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _PrimaryButton({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.x2l),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.x2l),
            boxShadow: const [BoxShadow(color: AppColors.shadowSoft, blurRadius: 20, offset: Offset(0, 4))],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: sansFont(fontWeight: FontWeight.w700, color: AppColors.primaryForeground),
          ),
        ),
      ),
    );
  }
}

class _ExactAlarmHint extends StatelessWidget {
  final VoidCallback onAllow;
  const _ExactAlarmHint({required this.onAllow});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.peach.withValues(alpha: 0.4),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.x2l),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.alarmClock, size: 16, color: AppColors.peachForeground),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your phone may delay the wake-up alarm by a few minutes. Allow "Alarms & reminders" for on-time alarms.',
              style: sansFont(fontSize: 12, color: AppColors.peachForeground, height: 1.4),
            ),
          ),
          TextButton(
            onPressed: onAllow,
            child: Text('Allow', style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
        ],
      ),
    );
  }
}

class _CustomDurationDialog extends StatefulWidget {
  final int? initialMinutes;

  const _CustomDurationDialog({this.initialMinutes});

  @override
  State<_CustomDurationDialog> createState() => _CustomDurationDialogState();
}

class _CustomDurationDialogState extends State<_CustomDurationDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialMinutes?.toString() ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: Text('Custom nap length', style: displayFont(fontSize: 18)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        style: sansFont(fontSize: 14),
        decoration: InputDecoration(
          suffixText: 'minutes',
          hintText: 'e.g. 25',
          hintStyle: sansFont(fontSize: 14, color: AppColors.mutedForeground),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: sansFont(fontWeight: FontWeight.w700))),
        TextButton(
          onPressed: () {
            final value = int.tryParse(_controller.text.trim());
            Navigator.pop(context, value != null && value > 0 && value <= 600 ? value : null);
          },
          child: Text('Set', style: sansFont(fontWeight: FontWeight.w700, color: AppColors.primary)),
        ),
      ],
    );
  }
}
