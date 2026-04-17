import 'dart:typed_data';

enum ChatMessageType { text, image, voice }

enum ChatMessageDeliveryStatus { sending, sent, failed }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.type,
    required this.sentAt,
    this.clientMessageId,
    this.sequence,
    this.status = ChatMessageDeliveryStatus.sent,
    this.text,
    this.mediaLabel,
    this.mediaBytes,
    this.mediaPath,
    this.voiceDuration = Duration.zero,
    this.readCount = 0,
    this.recipientCount = 1,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final ChatMessageType type;
  final DateTime sentAt;
  final String? clientMessageId;
  final int? sequence;
  final ChatMessageDeliveryStatus status;
  final String? text;
  final String? mediaLabel;
  final Uint8List? mediaBytes;
  final String? mediaPath;
  final Duration voiceDuration;
  final int readCount;
  final int recipientCount;

  String get previewText {
    switch (type) {
      case ChatMessageType.text:
        return text ?? '[消息]';
      case ChatMessageType.image:
        final label = mediaLabel;
        return label == null || label.isEmpty ? '[图片]' : '[图片] $label';
      case ChatMessageType.voice:
        final seconds = voiceDuration.inSeconds <= 0
            ? 1
            : voiceDuration.inSeconds;
        return '[语音] ${seconds}s';
    }
  }

  ChatMessage copyWith({
    String? id,
    String? clientMessageId,
    int? sequence,
    ChatMessageDeliveryStatus? status,
    DateTime? sentAt,
    int? readCount,
    int? recipientCount,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      conversationId: conversationId,
      senderId: senderId,
      type: type,
      sentAt: sentAt ?? this.sentAt,
      clientMessageId: clientMessageId ?? this.clientMessageId,
      sequence: sequence ?? this.sequence,
      status: status ?? this.status,
      text: text,
      mediaLabel: mediaLabel,
      mediaBytes: mediaBytes,
      mediaPath: mediaPath,
      voiceDuration: voiceDuration,
      readCount: readCount ?? this.readCount,
      recipientCount: recipientCount ?? this.recipientCount,
    );
  }
}
