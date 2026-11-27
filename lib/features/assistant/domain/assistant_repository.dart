import 'assistant_conversation.dart';
import 'assistant_reply.dart';

abstract interface class AssistantRepository {
  Future<AssistantReply> ask(String question, String languageCode);
  Stream<List<AssistantConversation>> watchHistory();
}
