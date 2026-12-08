import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/nap/services/nap_timer_service.dart';

class TrackScreen extends StatefulWidget {
  const TrackScreen({super.key});

  @override
  State<TrackScreen> createState() => _TrackScreenState();
}

String _todayKey() {
  final now = DateTime.now();
  return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
}

/// One day's check-in. [date] is the local day (yyyy-mm-dd) it belongs to;
/// a stored state from an earlier day is discarded on load.
class _TrackState {
  String date;
  int water;
  String? mood;
  int steps;
  double sleep;
  int kicks;

  _TrackState({
    required this.date,
    required this.water,
    required this.mood,
    required this.steps,
    required this.sleep,
    required this.kicks,
  });

  factory _TrackState.fresh() => _TrackState(date: _todayKey(), water: 0, mood: null, steps: 0, sleep: 0, kicks: 0);

  Map<String, dynamic> toJson() =>
      {'date': date, 'water': water, 'mood': mood, 'steps': steps, 'sleep': sleep, 'kicks': kicks};

  factory _TrackState.fromJson(Map<String, dynamic> json) => _TrackState(
        date: json['date'] as String? ?? '',
        water: (json['water'] as num?)?.toInt() ?? 0,
        mood: json['mood'] as String?,
        steps: (json['steps'] as num?)?.toInt() ?? 0,
        sleep: (json['sleep'] as num?)?.toDouble() ?? 0,
        kicks: (json['kicks'] as num?)?.toInt() ?? 0,
      );
}

class _TrackScreenState extends State<TrackScreen> with WidgetsBindingObserver {
  static const _key = 'aanya.track.v1';
  var _s = _TrackState.fresh();

  static const _moods = [
    (label: 'Great', icon: LucideIcons.smile, tone: AppTone.sage),
    (label: 'Okay', icon: LucideIcons.meh, tone: AppTone.peach),
    (label: 'Low', icon: LucideIcons.frown, tone: AppTone.blush),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Start a fresh day if the app was left open past midnight.
    if (state == AppLifecycleState.resumed && _s.date != _todayKey() && mounted) {
      setState(() => _s = _TrackState.fresh());
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || !mounted) return;
    try {
      final loaded = _TrackState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (loaded.date != _todayKey()) return; // yesterday's log: start fresh
      setState(() => _s = loaded);
    } catch (_) {}
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_s.toJson()));
  }

  void _update(void Function() mutate) {
    setState(() {
      if (_s.date != _todayKey()) _s = _TrackState.fresh();
      mutate();
    });
    _persist();
  }

  Future<void> _editSteps() async {
    final controller = TextEditingController(text: _s.steps == 0 ? '' : '${_s.steps}');
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Steps today', style: displayFont(fontSize: 20)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          decoration: const InputDecoration(hintText: 'e.g. 4000'),
          onSubmitted: (v) => Navigator.pop(context, int.tryParse(v) ?? 0),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, int.tryParse(controller.text) ?? 0),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    _update(() => _s.steps = result.clamp(0, 100000));
  }

  Future<void> _editSleep() async {
    var value = _s.sleep;
    final result = await showDialog<double>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Sleep last night', style: displayFont(fontSize: 20)),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundIconButton(
                icon: LucideIcons.minus,
                size: 40,
                onTap: () => setDialogState(() => value = (value - 0.5).clamp(0, 16)),
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(_formatHours(value), maxLines: 1, style: displayFont(fontSize: 28)),
                ),
              ),
              _RoundIconButton(
                icon: LucideIcons.plus,
                filled: true,
                size: 40,
                onTap: () => setDialogState(() => value = (value + 0.5).clamp(0, 16)),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, value), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (result == null || !mounted) return;
    _update(() => _s.sleep = result);
  }

  static String _formatHours(double h) => h == h.roundToDouble() ? '${h.toInt()}h' : '${h.toStringAsFixed(1)}h';

  @override
  Widget build(BuildContext context) {
    return MobileShell(
      title: 'Today',
      subtitle: 'A gentle check-in with yourself',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Water.
            AppCard(
              withShadow: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const ToneIconTile(icon: LucideIcons.droplet, tone: AppTone.sage),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Water', maxLines: 1, overflow: TextOverflow.ellipsis, style: sansFont(fontWeight: FontWeight.w700)),
                            Text('Goal: 8 glasses', maxLines: 1, overflow: TextOverflow.ellipsis, style: sansFont(fontSize: 12, color: AppColors.mutedForeground)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _RoundIconButton(
                            icon: LucideIcons.minus,
                            onTap: () => _update(() => _s.water = (_s.water - 1).clamp(0, 12)),
                          ),
                          SizedBox(
                            width: 32,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('${_s.water}', textAlign: TextAlign.center, style: displayFont(fontSize: 20)),
                            ),
                          ),
                          _RoundIconButton(
                            icon: LucideIcons.plus,
                            filled: true,
                            onTap: () => _update(() => _s.water = (_s.water + 1).clamp(0, 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: List.generate(8, (i) {
                      return Expanded(
                        child: Container(
                          margin: EdgeInsets.only(right: i == 7 ? 0 : 6),
                          height: 8,
                          decoration: BoxDecoration(
                            color: i < _s.water ? AppColors.sage : AppColors.muted,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Mood.
            AppCard(
              withShadow: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('How are you feeling?', style: sansFont(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Row(
                    children: _moods.map((m) {
                      final active = _s.mood == m.label;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: m == _moods.last ? 0 : 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(AppRadius.x2l),
                            onTap: () => _update(() => _s.mood = m.label),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: active ? AppColors.blush : AppColors.background,
                                border: Border.all(color: active ? AppColors.blush : AppColors.border),
                                borderRadius: BorderRadius.circular(AppRadius.x2l),
                              ),
                              child: Column(
                                children: [
                                  Icon(m.icon, size: 20, color: active ? AppColors.blushForeground : AppColors.foreground),
                                  const SizedBox(height: 6),
                                  Text(m.label, style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: active ? AppColors.blushForeground : AppColors.foreground)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: AppCard(
                    withShadow: true,
                    onTap: _editSteps,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(LucideIcons.footprints, size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          const Expanded(child: SectionLabel('Steps')),
                          const Icon(LucideIcons.pencil, size: 12, color: AppColors.mutedForeground),
                        ]),
                        const SizedBox(height: 6),
                        Text(_formatNumber(_s.steps), maxLines: 1, overflow: TextOverflow.ellipsis, style: displayFont(fontSize: 22)),
                        Text(_s.steps == 0 ? 'Tap to log' : 'Gentle walk today', maxLines: 1, overflow: TextOverflow.ellipsis, style: sansFont(fontSize: 11, color: AppColors.mutedForeground)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppCard(
                    withShadow: true,
                    onTap: _editSleep,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(LucideIcons.moon, size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          const Expanded(child: SectionLabel('Sleep')),
                          const Icon(LucideIcons.pencil, size: 12, color: AppColors.mutedForeground),
                        ]),
                        const SizedBox(height: 6),
                        Text(_formatHours(_s.sleep), maxLines: 1, overflow: TextOverflow.ellipsis, style: displayFont(fontSize: 22)),
                        Text(_s.sleep == 0 ? 'Tap to log' : 'Rest is medicine', maxLines: 1, overflow: TextOverflow.ellipsis, style: sansFont(fontSize: 11, color: AppColors.mutedForeground)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Baby kicks.
            AppCard(
              withShadow: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const ToneIconTile(icon: LucideIcons.heart, tone: AppTone.blush),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Baby kicks', maxLines: 1, overflow: TextOverflow.ellipsis, style: sansFont(fontWeight: FontWeight.w700)),
                            Text('Tap + for each movement you feel', maxLines: 2, overflow: TextOverflow.ellipsis, style: sansFont(fontSize: 12, color: AppColors.mutedForeground)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _RoundIconButton(
                            icon: LucideIcons.minus,
                            size: 36,
                            onTap: () => _update(() => _s.kicks = (_s.kicks - 1).clamp(0, 999)),
                          ),
                          SizedBox(
                            width: 40,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('${_s.kicks}', textAlign: TextAlign.center, style: displayFont(fontSize: 22)),
                            ),
                          ),
                          _RoundIconButton(
                            icon: LucideIcons.plus,
                            filled: true,
                            tone: AppTone.blush,
                            size: 36,
                            onTap: () => _update(() => _s.kicks = (_s.kicks + 1).clamp(0, 999)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'A common guide is about 10 movements within 2 hours while your baby is active. '
                    'If movements slow down or change, contact your doctor or maternity unit straight away.',
                    style: sansFont(fontSize: 11, color: AppColors.mutedForeground, height: 1.4),
                  ),
                  if (_s.kicks > 0)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _update(() => _s.kicks = 0),
                        icon: const Icon(LucideIcons.rotateCcw, size: 14),
                        label: const Text('Reset count'),
                        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Nap timer.
            AppCard(
              withShadow: true,
              onTap: () => context.push('/nap'),
              child: Row(
                children: [
                  const ToneIconTile(icon: LucideIcons.moon, tone: AppTone.blush),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Nap timer', style: sansFont(fontWeight: FontWeight.w700)),
                        ListenableBuilder(
                          listenable: NapTimerService.instance,
                          builder: (context, _) => Text(
                            NapTimerService.instance.isRunning ? 'Currently napping — tap to view' : 'Start tracking a nap',
                            style: sansFont(fontSize: 12, color: AppColors.mutedForeground),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.mutedForeground),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  static String _formatNumber(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final bool filled;
  final AppTone? tone;
  final double size;
  final VoidCallback onTap;

  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.filled = false,
    this.tone,
    this.size = 32,
  });

  @override
  Widget build(BuildContext context) {
    final bg = filled ? (tone?.background ?? AppColors.primary) : Colors.transparent;
    final fg = filled ? (tone?.foreground ?? AppColors.primaryForeground) : AppColors.foreground;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: filled ? null : Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: size * 0.44, color: fg),
      ),
    );
  }
}
