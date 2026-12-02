enum ChatRole { assistant, user }

class ChatMessage {
  const ChatMessage(this.role, this.text);

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    ChatRole.values.byName(json['role'] as String),
    json['content'] as String,
  );

  final ChatRole role;
  final String text;

  Map<String, String> toJson() => {'role': role.name, 'content': text};
}
