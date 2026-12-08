import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/chat/models/chat_message.dart';
import 'package:natal_iq/features/chat/services/chat_storage.dart';

/// Chat home (`/chat`): past conversations with Aanya plus a "New chat"
/// button. With [initialQuery] (`/chat?q=…[&mode=caregiver]`) it instead
/// opens a brand-new thread that auto-sends the question once.
class ChatEntryScreen extends StatefulWidget {
  final String? initialQuery;
  final String? mode;

  const ChatEntryScreen({super.key, this.initialQuery, this.mode});

  @override
  State<ChatEntryScreen> createState() => _ChatEntryScreenState();
}

class _ChatEntryScreenState extends State<ChatEntryScreen> {
  List<ChatThread>? _threads;
  bool _loadFailed = false;
  bool _redirecting = false;

  String? get _query {
    final q = widget.initialQuery?.trim();
    return q == null || q.isEmpty ? null : q;
  }

  @override
  void initState() {
    super.initState();
    if (_query != null) {
      _redirecting = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _openDeepLink());
    } else {
      _reload();
    }
  }

  Future<void> _reload() async {
    try {
      final threads = await ChatStorage.loadNonEmptyThreads();
      if (!mounted) return;
      setState(() {
        _threads = threads;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadFailed = true);
    }
  }

  void _openDeepLink() {
    if (!mounted) return;
    final id = ChatStorage.newThreadId();
    final params = <String, String>{
      'q': _query!,
      if (widget.mode == kChatModeCaregiver) 'mode': kChatModeCaregiver,
    };
    context.pushReplacement(Uri(path: '/chat/$id', queryParameters: params).toString());
  }

  Future<void> _newChat() async {
    // The thread is only saved once the first message is sent.
    await context.push('/chat/${ChatStorage.newThreadId()}');
    if (mounted) _reload();
  }

  Future<void> _open(ChatThread thread) async {
    await context.push('/chat/${thread.id}');
    if (mounted) _reload();
  }

  Future<bool> _confirmDelete(ChatThread thread) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Delete this conversation?', style: displayFont(fontSize: 18)),
        content: Text(
          '"${thread.title}" will be removed from this device.',
          style: sansFont(fontSize: 13, color: AppColors.mutedForeground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: sansFont(fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: sansFont(fontWeight: FontWeight.w700, color: AppColors.destructive)),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _delete(ChatThread thread, {bool alreadyConfirmed = false}) async {
    if (!alreadyConfirmed && !await _confirmDelete(thread)) return;
    if (!mounted) return;
    // Drop it from the list right away (required for Dismissible).
    setState(() => _threads?.removeWhere((t) => t.id == thread.id));
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ChatStorage.deleteThread(thread.id);
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text("Couldn't delete that conversation. Please try again.")));
    }
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    if (_redirecting) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return MobileShell(
      title: 'Ask Aanya',
      subtitle: 'Gentle guidance, not diagnosis',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _newChat,
                icon: const Icon(LucideIcons.messageCirclePlus, size: 18),
                label: Text('New chat', style: sansFont(fontSize: 15, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.primaryForeground,
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.x2l)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Builder(
              builder: (context) {
                if (_loadFailed && _threads == null) {
                  return _Message(
                    text: "Couldn't load your conversations.",
                    actionLabel: 'Retry',
                    onAction: _reload,
                  );
                }
                if (_threads == null) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final threads = _threads!;
                if (threads.isEmpty) {
                  return const _Message(
                    text: "No conversations yet. Start a new chat — ask Aanya anything about your pregnancy.",
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('Recent conversations', padding: EdgeInsets.only(bottom: 8)),
                    for (final t in threads)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Dismissible(
                          key: ValueKey(t.id),
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (_) => _confirmDelete(t),
                          onDismissed: (_) => _delete(t, alreadyConfirmed: true),
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: AppColors.destructive.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(AppRadius.x2l),
                            ),
                            child: const Icon(LucideIcons.trash2, size: 18, color: AppColors.destructive),
                          ),
                          child: _ThreadTile(thread: t, onTap: () => _open(t), onDelete: () => _delete(t)),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ThreadTile extends StatelessWidget {
  final ChatThread thread;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const _ThreadTile({required this.thread, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final last = thread.messages.isEmpty ? null : thread.messages.last;
    final preview = last == null
        ? ''
        : '${last.role == ChatRole.assistant ? 'Aanya: ' : 'You: '}${last.text.replaceAll(RegExp(r'\s+'), ' ')}';
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  thread.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sansFont(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                if (preview.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    preview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: sansFont(fontSize: 12, color: AppColors.mutedForeground, height: 1.4),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  [
                    _relativeTime(DateTime.fromMillisecondsSinceEpoch(thread.updatedAt)),
                    if (thread.isCaregiver) 'Caregiver',
                  ].join(' · '),
                  style: sansFont(fontSize: 11, color: AppColors.mutedForeground),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Conversation options',
            icon: const Icon(LucideIcons.ellipsisVertical, size: 16, color: AppColors.mutedForeground),
            color: AppColors.card,
            onSelected: (_) => onDelete(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'delete',
                child: Text('Delete', style: sansFont(fontSize: 14, color: AppColors.destructive)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _relativeTime(DateTime time) {
  final now = DateTime.now();
  final diff = now.difference(time);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24 && now.day == time.day) return '${diff.inHours}h ago';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(time.year, time.month, time.day);
  final days = today.difference(day).inDays;
  if (days == 1) return 'Yesterday';
  if (days < 7) return '${days}d ago';
  return DateFormat(time.year == now.year ? 'd MMM' : 'd MMM y').format(time);
}

class _Message extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _Message({required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center, style: sansFont(fontSize: 13, color: AppColors.mutedForeground)),
            if (actionLabel != null)
              TextButton(onPressed: onAction, child: Text(actionLabel!, style: sansFont(fontWeight: FontWeight.w700))),
          ],
        ),
      ),
    );
  }
}
