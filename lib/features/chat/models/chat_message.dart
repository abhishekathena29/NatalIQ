enum ChatRole { user, assistant }

class ChatMessage {
  final String id;
  final ChatRole role;
  final String text;

  const ChatMessage({required this.id, required this.role, required this.text});

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'text': text,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String,
        role: (json['role'] as String) == 'user' ? ChatRole.user : ChatRole.assistant,
        text: json['text'] as String,
      );
}

/// Who is asking in a thread. [caregiver] threads tell Aanya that a
/// partner/caregiver (not the pregnant person) is asking.
const kChatModeCaregiver = 'caregiver';

class ChatThread {
  final String id;
  final String title;
  final int updatedAt;
  final List<ChatMessage> messages;

  /// null for the default (pregnant person) mode, or [kChatModeCaregiver].
  final String? mode;

  const ChatThread({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.messages,
    this.mode,
  });

  bool get isCaregiver => mode == kChatModeCaregiver;

  ChatThread copyWith({String? title, int? updatedAt, List<ChatMessage>? messages}) {
    return ChatThread(
      id: id,
      title: title ?? this.title,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
      mode: mode,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'updatedAt': updatedAt,
        'messages': messages.map((m) => m.toJson()).toList(),
        if (mode != null) 'mode': mode,
      };

  factory ChatThread.fromJson(Map<String, dynamic> json) => ChatThread(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'New conversation',
        updatedAt: json['updatedAt'] as int? ?? 0,
        messages: (json['messages'] as List? ?? const [])
            .map((m) => ChatMessage.fromJson(m as Map<String, dynamic>))
            .toList(),
        mode: json['mode'] as String?,
      );
}
