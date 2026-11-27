class AssistantConversation {
  const AssistantConversation({
    required this.id,
    required this.question,
    required this.status,
    required this.citations,
    this.answer,
    this.error,
  });

  final String id;
  final String question;
  final String status;
  final String? answer;
  final String? error;
  final List<String> citations;

  factory AssistantConversation.fromMap(
    String id,
    Map<String, Object?> data,
  ) {
    final rawCitations = data['citations'];
    return AssistantConversation(
      id: id,
      question: data['question'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      answer: data['answer'] as String?,
      error: data['error'] as String?,
      citations: rawCitations is List
          ? rawCitations.whereType<String>().toList(growable: false)
          : const [],
    );
  }
}
