import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';

/// Questions shown on the rotating "Ask Aanya" card. `trimester` 0 means
/// relevant at any stage; 1–3 favours that trimester.
const _questions = <(String, int)>[
  ('Is it safe to eat papaya during pregnancy?', 0),
  ('How much water should I drink each day?', 0),
  ('Which foods should I avoid while pregnant?', 0),
  ('Is it okay to have coffee or tea?', 0),
  ('What exercises are safe for me right now?', 0),
  ('How can I sleep more comfortably?', 0),
  ('What should I ask at my next check-up?', 0),
  ('Is it normal to feel anxious or low?', 0),
  ('How can I ease heartburn naturally?', 0),
  ('Why do I need iron and folic acid?', 0),
  ('How can I manage morning sickness?', 1),
  ('Why am I so tired in early pregnancy?', 1),
  ('Which first-trimester scans are important?', 1),
  ('When will I start feeling my baby move?', 2),
  ('How can I ease back pain in pregnancy?', 2),
  ('What is the anomaly scan and when is it done?', 2),
  ('How do I count my baby’s kicks?', 3),
  ('What should I pack in my hospital bag?', 3),
  ('How can I tell real labour from false labour?', 3),
  ('Which warning signs mean I should call my doctor?', 3),
];

/// The "Today for you" Aanya suggestion, shown right under the home hero
/// card. The journal entry point used to live here too — it's now the
/// floating action button on Home instead (see HomeScreen).
class JournalSuggestionsSection extends StatelessWidget {
  /// Current pregnancy week, if known — used to favour relevant questions.
  final int? week;
  const JournalSuggestionsSection({super.key, this.week});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(LucideIcons.sparkles, size: 16, color: AppColors.primary),
              SizedBox(width: 8),
              SectionLabel('Today for you'),
            ],
          ),
          const SizedBox(height: 12),
          _RotatingAskCard(week: week),
        ],
      ),
    );
  }
}

class _RotatingAskCard extends StatefulWidget {
  final int? week;
  const _RotatingAskCard({this.week});

  @override
  State<_RotatingAskCard> createState() => _RotatingAskCardState();
}

class _RotatingAskCardState extends State<_RotatingAskCard> with WidgetsBindingObserver {
  static const _interval = Duration(seconds: 5);

  late List<String> _order;
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _order = _buildOrder(widget.week);
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void didUpdateWidget(covariant _RotatingAskCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_trimesterOf(oldWidget.week) != _trimesterOf(widget.week)) {
      _order = _buildOrder(widget.week);
      _index = 0;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % _order.length);
    });
  }

  static int _trimesterOf(int? week) {
    if (week == null) return 0;
    if (week <= 13) return 1;
    if (week <= 27) return 2;
    return 3;
  }

  /// Day-seeded shuffle so the first question changes daily; questions for
  /// the user's trimester are moved towards the front and repeated once so
  /// they come up a little more often.
  static List<String> _buildOrder(int? week) {
    final now = DateTime.now();
    final rng = Random(now.year * 1000 + now.month * 50 + now.day);
    final trimester = _trimesterOf(week);
    final relevant = <String>[];
    final general = <String>[];
    for (final (q, t) in _questions) {
      if (t == 0) {
        general.add(q);
      } else if (trimester == 0 || t == trimester) {
        relevant.add(q);
      }
    }
    relevant.shuffle(rng);
    general.shuffle(rng);
    // Interleave: relevant, general, general, relevant, ...
    final order = <String>[];
    var r = 0, g = 0;
    while (r < relevant.length || g < general.length) {
      if (r < relevant.length) order.add(relevant[r++]);
      for (var k = 0; k < 2 && g < general.length; k++) {
        order.add(general[g++]);
      }
    }
    return order;
  }

  @override
  Widget build(BuildContext context) {
    final question = _order[_index];
    final questionStyle = displayFont(fontSize: 19, height: 1.3);
    // Reserve room for three lines so the card height stays stable as
    // questions change length (scales with the user's text size).
    final reservedHeight = MediaQuery.textScalerOf(context).scale(19) * 1.3 * 3 + 2;

    return Semantics(
      button: true,
      label: 'Ask Aanya: $question',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.x2l),
        onTap: () => context.push('/chat?q=${Uri.encodeComponent(question)}'),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppRadius.x2l),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.peach.withValues(alpha: 0.6),
                AppColors.blush.withValues(alpha: 0.4),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ASK AANYA', style: sansFont(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary, letterSpacing: 1.1)),
              const SizedBox(height: 8),
              SizedBox(
                height: reservedHeight,
                width: double.infinity,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 450),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.topLeft,
                    children: [...previous, ?current],
                  ),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Text(
                    '“$question”',
                    key: ValueKey(question),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: questionStyle,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('Tap to ask', style: sansFont(fontSize: 11, color: AppColors.foreground.withValues(alpha: 0.6))),
            ],
          ),
        ),
      ),
    );
  }
}
