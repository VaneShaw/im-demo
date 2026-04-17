import '../models/chat_message.dart';
import '../models/chat_user.dart';
import '../models/conversation_summary.dart';
import '../models/image_attachment.dart';
import '../models/voice_attachment.dart';

abstract class ImRepository {
  ChatUser get currentUser;

  ChatUser? getUser(String userId);

  Stream<List<ConversationSummary>> watchConversationSummaries();

  Stream<ConversationSummary?> watchConversation(String conversationId);

  Stream<List<ChatMessage>> watchMessages(String conversationId);

  void setActiveConversation(String? conversationId);

  Future<void> markConversationRead(String conversationId);

  Future<void> toggleReadReceipts(String conversationId, bool enabled);

  Future<void> sendTextMessage(String conversationId, String text);

  Future<void> retryTextMessage(ChatMessage message);

  Future<void> sendImageMessage(
    String conversationId, {
    required ImageAttachment attachment,
  });

  Future<void> sendVoiceMessage(
    String conversationId, {
    required VoiceAttachment attachment,
  });
}
