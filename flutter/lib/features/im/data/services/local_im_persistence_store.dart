import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/models/chat_message.dart';
import '../../domain/models/conversation_summary.dart';

class LocalImPersistenceSnapshot {
  const LocalImPersistenceSnapshot({
    required this.conversations,
    required this.messagesByConversation,
    required this.messageSequence,
  });

  final List<ConversationSummary> conversations;
  final Map<String, List<ChatMessage>> messagesByConversation;
  final int messageSequence;
}

class LocalImPersistenceStore {
  Future<LocalImPersistenceSnapshot?> load() async {
    final file = await _stateFile();
    if (!await file.exists()) {
      return null;
    }

    final raw = await file.readAsString();
    if (raw.trim().isEmpty) {
      return null;
    }

    final json = jsonDecode(raw) as Map<String, dynamic>;
    final conversationsJson =
        (json['conversations'] as List<dynamic>? ?? const <dynamic>[]);
    final messagesJson =
        (json['messagesByConversation'] as Map<String, dynamic>? ??
        const <String, dynamic>{});

    return LocalImPersistenceSnapshot(
      conversations: conversationsJson
          .map((item) => _conversationFromJson(item as Map<String, dynamic>))
          .toList(),
      messagesByConversation: messagesJson.map(
        (key, value) => MapEntry(
          key,
          (value as List<dynamic>)
              .map((item) => _messageFromJson(item as Map<String, dynamic>))
              .toList(),
        ),
      ),
      messageSequence: (json['messageSequence'] as num?)?.toInt() ?? 100,
    );
  }

  Future<void> save(LocalImPersistenceSnapshot snapshot) async {
    final file = await _stateFile();
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }

    final payload = <String, dynamic>{
      'version': 1,
      'messageSequence': snapshot.messageSequence,
      'conversations': snapshot.conversations.map(_conversationToJson).toList(),
      'messagesByConversation': snapshot.messagesByConversation.map(
        (key, value) => MapEntry(key, value.map(_messageToJson).toList()),
      ),
    };

    await file.writeAsString(jsonEncode(payload));
  }

  Future<File> _stateFile() async {
    final root = await getApplicationDocumentsDirectory();
    return File('${root.path}/im_storage/state.json');
  }

  Map<String, dynamic> _conversationToJson(ConversationSummary item) {
    return <String, dynamic>{
      'id': item.id,
      'title': item.title,
      'type': item.type.name,
      'avatarLabel': item.avatarLabel,
      'avatarColor': item.avatarColor.toARGB32(),
      'avatarUrl': item.avatarUrl,
      'lastMessagePreview': item.lastMessagePreview,
      'lastMessageSenderName': item.lastMessageSenderName,
      'lastMessageAt': item.lastMessageAt.toIso8601String(),
      'unreadCount': item.unreadCount,
      'isPinned': item.isPinned,
      'isMuted': item.isMuted,
      'isOnline': item.isOnline,
      'isEncrypted': item.isEncrypted,
      'showReadReceipts': item.showReadReceipts,
      'memberCount': item.memberCount,
      'draftText': item.draftText,
    };
  }

  ConversationSummary _conversationFromJson(Map<String, dynamic> json) {
    return ConversationSummary(
      id: json['id'] as String,
      title: json['title'] as String,
      type: ConversationType.values.byName(
        json['type'] as String? ?? ConversationType.direct.name,
      ),
      avatarLabel: json['avatarLabel'] as String,
      avatarColor: Color((json['avatarColor'] as num?)?.toInt() ?? 0xFF999999),
      avatarUrl: json['avatarUrl'] as String?,
      lastMessagePreview: json['lastMessagePreview'] as String? ?? '',
      lastMessageSenderName: json['lastMessageSenderName'] as String?,
      lastMessageAt: DateTime.parse(json['lastMessageAt'] as String),
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      isPinned: json['isPinned'] as bool? ?? false,
      isMuted: json['isMuted'] as bool? ?? false,
      isOnline: json['isOnline'] as bool? ?? false,
      isEncrypted: json['isEncrypted'] as bool? ?? false,
      showReadReceipts: json['showReadReceipts'] as bool? ?? true,
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 2,
      draftText: json['draftText'] as String?,
    );
  }

  Map<String, dynamic> _messageToJson(ChatMessage item) {
    return <String, dynamic>{
      'id': item.id,
      'conversationId': item.conversationId,
      'senderId': item.senderId,
      'type': item.type.name,
      'sentAt': item.sentAt.toIso8601String(),
      'clientMessageId': item.clientMessageId,
      'sequence': item.sequence,
      'status': item.status.name,
      'text': item.text,
      'mediaLabel': item.mediaLabel,
      'mediaPath': item.mediaPath,
      'voiceDurationMs': item.voiceDuration.inMilliseconds,
      'readCount': item.readCount,
      'recipientCount': item.recipientCount,
    };
  }

  ChatMessage _messageFromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      conversationId: json['conversationId'] as String,
      senderId: json['senderId'] as String,
      type: ChatMessageType.values.byName(
        json['type'] as String? ?? ChatMessageType.text.name,
      ),
      sentAt: DateTime.parse(json['sentAt'] as String),
      clientMessageId: json['clientMessageId'] as String?,
      sequence: (json['sequence'] as num?)?.toInt(),
      status: ChatMessageDeliveryStatus.values.byName(
        json['status'] as String? ?? ChatMessageDeliveryStatus.sent.name,
      ),
      text: json['text'] as String?,
      mediaLabel: json['mediaLabel'] as String?,
      mediaPath: json['mediaPath'] as String?,
      voiceDuration: Duration(
        milliseconds: (json['voiceDurationMs'] as num?)?.toInt() ?? 0,
      ),
      readCount: (json['readCount'] as num?)?.toInt() ?? 0,
      recipientCount: (json['recipientCount'] as num?)?.toInt() ?? 1,
    );
  }
}
