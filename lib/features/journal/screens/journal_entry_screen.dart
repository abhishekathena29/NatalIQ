import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/features/journal/models/journal_entry.dart';
import 'package:natal_iq/features/journal/models/journal_insight.dart';
import 'package:natal_iq/features/journal/services/journal_insights.dart';
import 'package:natal_iq/features/journal/services/journal_storage.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';

/// Compose/edit screen for a single journal entry. When [entryId] is null
/// this creates a new entry; otherwise it loads and edits the existing one.
class JournalEntryScreen extends StatefulWidget {
  final String? entryId;
  const JournalEntryScreen({super.key, this.entryId});

  @override
  State<JournalEntryScreen> createState() => _JournalEntryScreenState();
}

class _JournalEntryScreenState extends State<JournalEntryScreen> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  JournalMood? _mood;
  bool _loaded = false;
  bool _saving = false;
  bool _notFound = false;
  JournalEntry? _existing;
  JournalInsight? _insight;

  // Last-saved (or loaded) values; the entry is dirty when the form differs.
  String _savedTitle = '';
  String _savedBody = '';
  JournalMood? _savedMood;

  // Last seen text, so cursor/selection-only notifications are ignored.
  String _lastTitleText = '';
  String _lastBodyText = '';

  bool get _isEditing => widget.entryId != null;
  bool get _canSave => _bodyController.text.trim().isNotEmpty;
  bool get _dirty =>
      _titleController.text.trim() != _savedTitle || _bodyController.text.trim() != _savedBody || _mood != _savedMood;

  @override
  void initState() {
    super.initState();
    _load();
    _titleController.addListener(_onTitleChanged);
    _bodyController.addListener(_onBodyChanged);
  }

  void _onTitleChanged() {
    if (_titleController.text == _lastTitleText) return;
    _lastTitleText = _titleController.text;
    if (mounted) setState(() {});
  }

  void _onBodyChanged() {
    if (_bodyController.text == _lastBodyText) return;
    _lastBodyText = _bodyController.text;
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    if (widget.entryId != null) {
      final entry = await JournalStorage.getEntry(widget.entryId!);
      if (entry != null) {
        _existing = entry;
        _savedTitle = entry.title.trim();
        _savedBody = entry.body.trim();
        _savedMood = entry.mood;
        _titleController.text = entry.title;
        _bodyController.text = entry.body;
        _mood = entry.mood;
      } else {
        _notFound = true;
      }
    }
    if (!mounted) return;
    setState(() => _loaded = true);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<bool> _save() async {
    if (!_canSave || _saving) return false;
    setState(() => _saving = true);
    final now = DateTime.now().millisecondsSinceEpoch;
    final entry = JournalEntry(
      id: _existing?.id ?? JournalStorage.newEntryId(),
      title: _titleController.text.trim(),
      body: _bodyController.text.trim(),
      mood: _mood,
      createdAt: _existing?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      await JournalStorage.upsertEntry(entry);
    } catch (_) {
      if (!mounted) return false;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Couldn't save this entry. Please try again.")));
      return false;
    }
    _existing = entry;
    _savedTitle = entry.title;
    _savedBody = entry.body;
    _savedMood = entry.mood;
    if (!mounted) return true;
    setState(() {
      _saving = false;
      _insight = JournalInsightsEngine.forEntry(entry);
    });
    return true;
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/journal');
    }
  }

  /// Back from the header arrow, the Done button or the system gesture.
  Future<void> _handleBack() async {
    if (!_dirty || _notFound) {
      _leave();
      return;
    }
    final canSave = _canSave;
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Discard changes?', style: displayFont(fontSize: 18)),
        content: Text(
          canSave ? "You have unsaved changes to this entry." : "What you've written so far won't be kept.",
          style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'keep'),
            child: Text('Keep editing', style: sansFont(fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: Text(
              'Discard',
              style: sansFont(fontWeight: FontWeight.w700, color: AppColors.destructive),
            ),
          ),
          if (canSave)
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'save'),
              child: Text(
                'Save',
                style: sansFont(fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
            ),
        ],
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'discard':
        _leave();
      case 'save':
        if (await _save() && mounted) _leave();
    }
  }

  Future<void> _delete() async {
    if (_existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Delete entry?', style: displayFont(fontSize: 18)),
        content: Text(
          'This journal entry will be permanently removed.',
          style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: sansFont(fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: sansFont(fontWeight: FontWeight.w700, color: AppColors.destructive),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await JournalStorage.deleteEntry(_existing!.id);
    if (!mounted) return;
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty || _notFound,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Container(
          decoration: const BoxDecoration(gradient: appGradientWarm),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                color: AppColors.background.withValues(alpha: 0.6),
                child: Column(
                  children: [
                    _buildHeader(context),
                    Expanded(
                      child: !_loaded
                          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                          : _notFound
                          ? _buildNotFound()
                          : _buildBody(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotFound() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.fileQuestion, size: 40, color: AppColors.mutedForeground),
            const SizedBox(height: 12),
            Text('This entry no longer exists', textAlign: TextAlign.center, style: displayFont(fontSize: 18)),
            const SizedBox(height: 6),
            Text(
              'It may have been deleted.',
              textAlign: TextAlign.center,
              style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _leave,
              child: Text('Back to journal', style: sansFont(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final dirty = _dirty;
    final showDone = !dirty && _existing != null;
    final saveEnabled = dirty && _canSave && !_saving;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.background.withValues(alpha: 0.95), AppColors.background.withValues(alpha: 0.7)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: _handleBack,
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
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _notFound ? 'Journal' : (_isEditing ? 'Edit entry' : 'New entry'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: displayFont(fontSize: 18),
              ),
            ),
            if (_notFound)
              const SizedBox.shrink()
            else ...[
              if (_existing != null)
                IconButton(
                  onPressed: _delete,
                  icon: const Icon(LucideIcons.trash2, size: 18, color: AppColors.destructive),
                ),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: showDone ? _leave : (saveEnabled ? _save : null),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: showDone || saveEnabled ? AppColors.primary : AppColors.muted,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    showDone ? 'Done' : 'Save',
                    style: sansFont(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: showDone || saveEnabled ? AppColors.primaryForeground : AppColors.mutedForeground,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_insight != null && !_dirty) ...[
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ToneIconTile(icon: _insight!.icon, tone: _insight!.tone),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_insight!.headline, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                          _insight!.body,
                          style: sansFont(fontSize: 13, color: AppColors.mutedForeground, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
          Text(
            'HOW ARE YOU FEELING?',
            style: sansFont(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.mutedForeground,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: JournalMood.values.map((m) {
              final selected = _mood == m;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _mood = selected ? null : m),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.blush : AppColors.card,
                      border: Border.all(color: selected ? AppColors.blush : AppColors.border),
                      shape: BoxShape.circle,
                    ),
                    child: Text(m.emoji, style: const TextStyle(fontSize: 20)),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: _titleController,
            style: displayFont(fontSize: 22),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: 'Title (optional)',
              hintStyle: displayFont(fontSize: 22, color: AppColors.mutedForeground.withValues(alpha: 0.5)),
            ),
          ),
          const SizedBox(height: 4),
          Container(height: 1.5, color: AppColors.border),
          const SizedBox(height: 20),
          TextField(
            controller: _bodyController,
            minLines: 10,
            maxLines: null,
            style: sansFont(fontSize: 15, height: 1.6),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: "What's on your mind today?",
              hintStyle: sansFont(fontSize: 15, color: AppColors.mutedForeground.withValues(alpha: 0.6)),
            ),
          ),
        ],
      ),
    );
  }
}
