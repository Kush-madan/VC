/// Represents a single message in the Volunteer Connect AI chat session.
class ChatMessage {
  final String id;
  final ChatRole role;
  final String content;
  final DateTime timestamp;

  /// True while the AI is still generating its response (shows typing bubble).
  final bool isLoading;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.isLoading = false,
  });

  bool get isUser => role == ChatRole.user;
  bool get isAssistant => role == ChatRole.assistant;

  /// Creates a copy with updated fields — used to swap a loading bubble for
  /// the real AI response without re-inserting into the list.
  ChatMessage copyWith({
    String? content,
    bool? isLoading,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      content: content ?? this.content,
      timestamp: timestamp,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  /// Serialises to the format Groq / OpenAI-compatible APIs expect.
  Map<String, String> toApiMessage() => {
        'role': role.name,
        'content': content,
      };
}

enum ChatRole { user, assistant }
