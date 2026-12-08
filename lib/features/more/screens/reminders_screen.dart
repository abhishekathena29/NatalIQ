import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/services/local_notifications.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/more/models/reminder.dart';
import 'package:natal_iq/features/more/services/reminder_notifications.dart';
import 'package:natal_iq/features/more/services/reminder_storage.dart';

/// Quick-fill ideas shown in the add sheet.
const _suggestions = [
  (label: 'Prenatal vitamin', iconKey: 'pill', hour: 8, minute: 0),
  (label: 'Iron supplement', iconKey: 'pill', hour: 13, minute: 0),
  (label: 'Drink some water', iconKey: 'water', hour: 11, minute: 0),
  (label: 'Gentle walk', iconKey: 'walk', hour: 18, minute: 30),
];

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> with WidgetsBindingObserver {
  List<Reminder>? _reminders;

  /// True when at least one reminder is on but the OS blocks notifications.
  bool _notificationsBlocked = false;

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
    // The user may have changed notification settings while away.
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final reminders = await ReminderStorage.load();
    final anyOn = reminders.any((r) => r.enabled);
    final blocked = anyOn && !await LocalNotifications.instance.areNotificationsEnabled();
    if (!mounted) return;
    setState(() {
      _reminders = reminders;
      _notificationsBlocked = blocked;
    });
  }

  /// Saves and (re)schedules [reminder]. When it's on but notifications
  /// aren't allowed, it's saved as paused and the user is told why.
  Future<void> _save(Reminder reminder, {bool askPermission = false}) async {
    await ReminderStorage.upsert(reminder);
    final ok = await ReminderNotifications.instance.sync(reminder, askPermission: askPermission);
    if (!ok && reminder.enabled) {
      await ReminderStorage.upsert(reminder.copyWith(enabled: false));
      _showBlockedSnack(reminder);
    }
    await _load();
  }

  void _showBlockedSnack(Reminder reminder) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(seconds: 8),
        content: const Text(
          'Notifications are off for Natal IQ, so this reminder is saved but paused. '
          'Allow notifications in your phone’s Settings → Apps → Natal IQ → Notifications, then switch it on.',
        ),
        action: SnackBarAction(
          label: 'Try again',
          onPressed: () => _save(reminder.copyWith(enabled: true), askPermission: true),
        ),
      ));
  }

  Future<void> _delete(Reminder reminder, {bool offerUndo = false}) async {
    await ReminderNotifications.instance.cancel(reminder);
    await ReminderStorage.delete(reminder.id);
    await _load();
    if (!offerUndo || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Deleted “${reminder.label}”'),
        action: SnackBarAction(label: 'Undo', onPressed: () => _save(reminder)),
      ));
  }

  Future<void> _retryPermission() async {
    final allowed = await LocalNotifications.instance.ensurePermission(force: true);
    if (!mounted) return;
    if (allowed) {
      for (final r in _reminders ?? const <Reminder>[]) {
        if (r.enabled) await ReminderNotifications.instance.sync(r);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please allow notifications in your phone’s Settings → Apps → Natal IQ → Notifications.'),
      ));
    }
    await _load();
  }

  Future<void> _openEditor([Reminder? existing]) async {
    final result = await showModalBottomSheet<_EditorResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _ReminderEditor(existing: existing),
    );
    if (result == null) return;
    if (result.delete && existing != null) {
      await _delete(existing, offerUndo: true);
    } else if (result.reminder != null) {
      await _save(result.reminder!, askPermission: result.reminder!.enabled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reminders = _reminders;
    return MobileShell(
      title: 'Reminders',
      subtitle: 'Little nudges of care',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_notificationsBlocked)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  onTap: _retryPermission,
                  child: Row(
                    children: [
                      const Icon(LucideIcons.bellOff, size: 18, color: AppColors.destructive),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Notifications are off for Natal IQ, so reminders won’t appear. Tap to allow, or turn them on in your phone’s Settings.',
                          style: sansFont(fontSize: 12, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (reminders == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
              )
            else if (reminders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    'No reminders yet. Add one for vitamins, water,\nappointments — anything you want a nudge for.',
                    textAlign: TextAlign.center,
                    style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.5),
                  ),
                ),
              )
            else
              ...reminders.map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Dismissible(
                      key: ValueKey(r.id),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) async {
                        await _delete(r, offerUndo: true);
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
                        onTap: () => _openEditor(r),
                        child: Row(
                          children: [
                            ToneIconTile(icon: r.icon, tone: r.tone, size: 44),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.label, maxLines: 2, overflow: TextOverflow.ellipsis, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                                  Text('Every day · ${r.time.format(context)}', style: sansFont(fontSize: 11, color: AppColors.mutedForeground)),
                                ],
                              ),
                            ),
                            _ReminderSwitch(
                              on: r.enabled,
                              onChanged: () => _save(r.copyWith(enabled: !r.enabled), askPermission: !r.enabled),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )),
            DottedButton(
              onTap: () => _openEditor(),
              icon: LucideIcons.bell,
              label: 'Add reminder',
            ),
            if (reminders != null && reminders.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Center(
                  child: Text(
                    'Tap a reminder to edit it, or swipe left to delete.',
                    style: sansFont(fontSize: 11, color: AppColors.mutedForeground),
                  ),
                ),
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _EditorResult {
  final Reminder? reminder;
  final bool delete;
  const _EditorResult.save(this.reminder) : delete = false;
  const _EditorResult.delete()
      : reminder = null,
        delete = true;
}

class _ReminderEditor extends StatefulWidget {
  final Reminder? existing;
  const _ReminderEditor({this.existing});

  @override
  State<_ReminderEditor> createState() => _ReminderEditorState();
}

class _ReminderEditorState extends State<_ReminderEditor> {
  late final TextEditingController _label;
  late TimeOfDay _time;
  late String _iconKey;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _label = TextEditingController(text: e?.label ?? '');
    _time = e?.time ?? const TimeOfDay(hour: 9, minute: 0);
    _iconKey = e?.iconKey ?? 'pill';
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _submit() {
    final label = _label.text.trim();
    if (label.isEmpty) return;
    final e = widget.existing;
    final reminder = e != null
        ? e.copyWith(label: label, time: _time, iconKey: _iconKey, enabled: true)
        : Reminder(
            id: ReminderStorage.newId(),
            label: label,
            time: _time,
            iconKey: _iconKey,
            enabled: true,
            notificationId: ReminderStorage.newNotificationId(),
          );
    Navigator.pop(context, _EditorResult.save(reminder));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 +
            (MediaQuery.viewInsetsOf(context).bottom > 0
                ? MediaQuery.viewInsetsOf(context).bottom
                : MediaQuery.viewPaddingOf(context).bottom),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isEdit ? 'Edit reminder' : 'New reminder', style: displayFont(fontSize: 20)),
            if (!isEdit) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in _suggestions)
                    ActionChip(
                      label: Text(s.label, style: sansFont(fontSize: 12, fontWeight: FontWeight.w700)),
                      backgroundColor: AppColors.background,
                      side: const BorderSide(color: AppColors.border),
                      shape: const StadiumBorder(),
                      onPressed: () => setState(() {
                        _label.text = s.label;
                        _iconKey = s.iconKey;
                        _time = TimeOfDay(hour: s.hour, minute: s.minute);
                      }),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            SectionLabel('What should we remind you about?', padding: const EdgeInsets.only(bottom: 6)),
            Container(
              decoration: BoxDecoration(
                color: AppColors.background,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppRadius.x2l),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _label,
                autofocus: !isEdit,
                maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                style: sansFont(fontSize: 14),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  counterText: '',
                  hintText: 'e.g. Prenatal vitamin',
                  hintStyle: sansFont(fontSize: 14, color: AppColors.mutedForeground),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SectionLabel('Time (every day)', padding: const EdgeInsets.only(bottom: 6)),
            AppCard(
              onTap: _pickTime,
              child: Row(
                children: [
                  const Icon(LucideIcons.clock, size: 18, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_time.format(context), style: sansFont(fontSize: 15, fontWeight: FontWeight.w700))),
                  Text('Change', style: sansFont(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionLabel('Icon', padding: const EdgeInsets.only(bottom: 6)),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final entry in reminderIcons.entries)
                  GestureDetector(
                    onTap: () => setState(() => _iconKey = entry.key),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.x2l),
                        border: Border.all(color: _iconKey == entry.key ? AppColors.primary : Colors.transparent, width: 2),
                      ),
                      padding: const EdgeInsets.all(2),
                      child: ToneIconTile(icon: entry.value.icon, tone: entry.value.tone, size: 40),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                if (isEdit) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, const _EditorResult.delete()),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.x2l)),
                      ),
                      child: Text('Delete', style: sansFont(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.destructive)),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _label,
                    builder: (context, value, _) => ElevatedButton(
                      onPressed: value.text.trim().isEmpty ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.primaryForeground,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.x2l)),
                      ),
                      child: Text(isEdit ? 'Save changes' : 'Add reminder', style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderSwitch extends StatelessWidget {
  final bool on;
  final VoidCallback onChanged;
  const _ReminderSwitch({required this.on, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    // Visual stays 44×24; the padding grows the hit area to 48×48.
    return Semantics(
      toggled: on,
      button: true,
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged,
      child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 24,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: on ? AppColors.primary : AppColors.muted,
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              color: AppColors.card,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 2, offset: Offset(0, 1))],
            ),
          ),
        ),
      ),
      ),
      ),
    );
  }
}

class DottedButton extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  final String label;
  const DottedButton({super.key, required this.onTap, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.x2l),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.card.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppRadius.x2l),
          border: Border.all(color: AppColors.border, width: 2, style: BorderStyle.solid),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: AppColors.mutedForeground),
            const SizedBox(width: 8),
            Text(label, style: sansFont(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.mutedForeground)),
          ],
        ),
      ),
    );
  }
}
