class AiMessage {
  const AiMessage({
    required this.id,
    required this.businessId,
    required this.conversationId,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String conversationId;
  final String role;
  final String content;
  final DateTime createdAt;

  factory AiMessage.fromJson(Map<String, Object?> json) => AiMessage(
    id: json['id'] as String,
    businessId: json['business_id'] as String,
    conversationId: json['conversation_id'] as String,
    role: json['role'] as String,
    content: json['content'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
  );
}
