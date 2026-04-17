import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/models/chat_message.dart';
import '../../domain/models/chat_user.dart';
import '../../domain/models/conversation_summary.dart';
import '../../domain/models/image_attachment.dart';
import '../../domain/models/voice_attachment.dart';
import '../../domain/repositories/im_repository.dart';
import '../services/local_im_media_store.dart';
import '../services/local_im_persistence_store.dart';

class LocalImRepository implements ImRepository {
  LocalImRepository._({
    required LocalImPersistenceStore? persistenceStore,
    required LocalImMediaStore? mediaStore,
    required bool enableSimulation,
  }) : _persistenceStore = persistenceStore,
       _mediaStore = mediaStore,
       _enableSimulation = enableSimulation {
    _seedUsers();
  }

  factory LocalImRepository.seeded() {
    final repository = LocalImRepository._(
      persistenceStore: null,
      mediaStore: null,
      enableSimulation: false,
    );
    repository._seedConversations();
    repository._emitConversationSummaries();
    return repository;
  }

  static Future<LocalImRepository> bootstrap({
    required LocalImPersistenceStore persistenceStore,
    required LocalImMediaStore mediaStore,
  }) async {
    final repository = LocalImRepository._(
      persistenceStore: persistenceStore,
      mediaStore: mediaStore,
      enableSimulation: true,
    );

    LocalImPersistenceSnapshot? snapshot;
    try {
      snapshot = await persistenceStore.load();
    } catch (_) {
      snapshot = null;
    }
    if (snapshot == null) {
      repository._seedConversations();
      await repository._persistNow();
    } else {
      repository._restoreSnapshot(snapshot);
    }

    repository._emitConversationSummaries();
    repository._startBackgroundSimulation();
    return repository;
  }

  @override
  final ChatUser currentUser = const ChatUser(
    id: 'me',
    name: '我',
    avatarLabel: '我',
    avatarColor: Color(0xFF0B6E4F),
  );

  final LocalImPersistenceStore? _persistenceStore;
  final LocalImMediaStore? _mediaStore;
  final bool _enableSimulation;
  final Random _random = Random();

  final Map<String, ChatUser> _users = <String, ChatUser>{};
  final List<ConversationSummary> _conversations = <ConversationSummary>[];
  final Map<String, List<ChatMessage>> _messagesByConversation =
      <String, List<ChatMessage>>{};

  final StreamController<List<ConversationSummary>>
  _conversationListController =
      StreamController<List<ConversationSummary>>.broadcast();
  final Map<String, StreamController<ConversationSummary?>>
  _conversationControllers = <String, StreamController<ConversationSummary?>>{};
  final Map<String, StreamController<List<ChatMessage>>> _messageControllers =
      <String, StreamController<List<ChatMessage>>>{};
  final Map<String, Timer> _pendingIncomingTimers = <String, Timer>{};
  final Map<String, int> _replyCursorByConversation = <String, int>{};

  Future<void> _saveQueue = Future<void>.value();
  Timer? _backgroundSimulationTimer;
  String? _activeConversationId;
  int _messageSequence = 100;

  static const Map<String, List<String>> _conversationReplyTemplates =
      <String, List<String>>{
        'c_1001': <String>[
          '下午 2 点之前我把修订版一起带过去。',
          '我刚把渲染图再看了一遍，层次感更顺了。',
          '收到，我再确认一下主绿色在不同光线下的表现。',
        ],
        'c_1002': <String>['周五见，我会提前一点到。', '太好了，我把行程也一起发你。', '收到，画廊那边我会顺路带上花。'],
        'c_1003': <String>[
          '我这里还有一组更克制的玻璃纹理，等下发群里。',
          '这个细节我喜欢，像层叠纸面一样克制。',
          '今晚我再整理一版可直接落地的色板。',
        ],
        'c_1004': <String>['文件已收到，我会在办公室等你。', '好的，签收后我再回你。', '我这边流程已经走完了。'],
        'c_1005': <String>['图片我看到了，构图很不错。', '这一张氛围非常对。', '收到，我晚点再仔细看看。'],
      };

  static const Map<String, List<String>> _backgroundTemplates =
      <String, List<String>>{
        'c_1001': <String>[
          '我把色板重新排了一版，等会儿发你。',
          '大厅那组石材纹理现在更柔和了。',
          '我刚和供应商确认过灯光样板。',
        ],
        'c_1002': <String>['别忘了周五带上那本画册。', '我已经预约好了入场时间。', '等你到了给我发消息。'],
        'c_1003': <String>[
          '我刚找到一张很像“建筑耳语”的参考。',
          '新的玻璃拟态动效看起来比上一版轻很多。',
          '大家别忘了把素材命名统一一下。',
        ],
        'c_1004': <String>['合同副本我已经归档。', '前台那边已经做好登记。', '文件袋我放在会客室了。'],
        'c_1005': <String>['这张照片的氛围感很足。', '我喜欢这个光线层次。', '稍后我也发你一张参考图。'],
      };

  @override
  ChatUser? getUser(String userId) => _users[userId];

  @override
  Stream<List<ConversationSummary>> watchConversationSummaries() {
    Future<void>.microtask(_emitConversationSummaries);
    return _conversationListController.stream;
  }

  @override
  Stream<ConversationSummary?> watchConversation(String conversationId) {
    final controller = _conversationControllers.putIfAbsent(
      conversationId,
      () => StreamController<ConversationSummary?>.broadcast(),
    );
    Future<void>.microtask(() => _emitConversation(conversationId));
    return controller.stream;
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    final controller = _messageControllers.putIfAbsent(
      conversationId,
      () => StreamController<List<ChatMessage>>.broadcast(),
    );
    Future<void>.microtask(() => _emitMessages(conversationId));
    return controller.stream;
  }

  @override
  void setActiveConversation(String? conversationId) {
    _activeConversationId = conversationId;
    if (conversationId != null) {
      unawaited(markConversationRead(conversationId));
    }
  }

  @override
  Future<void> markConversationRead(String conversationId) async {
    final conversation = _conversationById(conversationId);
    if (conversation == null || conversation.unreadCount == 0) {
      return;
    }

    _replaceConversation(conversation.copyWith(unreadCount: 0));
  }

  @override
  Future<void> toggleReadReceipts(String conversationId, bool enabled) async {
    final conversation = _conversationById(conversationId);
    if (conversation == null) {
      return;
    }

    _replaceConversation(conversation.copyWith(showReadReceipts: enabled));
  }

  @override
  Future<void> sendTextMessage(String conversationId, String text) {
    return _sendOutgoingMessage(
      ChatMessage(
        id: _nextMessageId(),
        conversationId: conversationId,
        senderId: currentUser.id,
        type: ChatMessageType.text,
        sentAt: DateTime.now(),
        status: ChatMessageDeliveryStatus.sending,
        text: text,
        recipientCount: _recipientCountForConversation(conversationId),
      ),
    );
  }

  @override
  Future<void> retryTextMessage(ChatMessage message) async {
    final text = message.text?.trim();
    if (message.type != ChatMessageType.text || text == null || text.isEmpty) {
      return;
    }

    _replaceMessage(message.conversationId, message.id, (current) {
      return current.copyWith(
        sentAt: DateTime.now(),
        status: ChatMessageDeliveryStatus.sending,
      );
    });

    await Future<void>.delayed(const Duration(milliseconds: 450));

    _replaceMessage(message.conversationId, message.id, (current) {
      return current.copyWith(status: ChatMessageDeliveryStatus.sent);
    });

    _scheduleReadReceiptProgress(message.conversationId, message.id);
    _scheduleAutoReply(message.conversationId, outgoingMessage: message);
  }

  @override
  Future<void> sendImageMessage(
    String conversationId, {
    required ImageAttachment attachment,
  }) async {
    final persistedPath = _mediaStore == null
        ? attachment.sourcePath
        : await _mediaStore.persistImage(attachment);

    await _sendOutgoingMessage(
      ChatMessage(
        id: _nextMessageId(),
        conversationId: conversationId,
        senderId: currentUser.id,
        type: ChatMessageType.image,
        sentAt: DateTime.now(),
        status: ChatMessageDeliveryStatus.sending,
        mediaLabel: attachment.name,
        mediaPath: persistedPath,
        recipientCount: _recipientCountForConversation(conversationId),
      ),
    );
  }

  @override
  Future<void> sendVoiceMessage(
    String conversationId, {
    required VoiceAttachment attachment,
  }) async {
    final persistedPath = _mediaStore == null
        ? attachment.filePath
        : await _mediaStore.persistVoice(attachment);

    await _sendOutgoingMessage(
      ChatMessage(
        id: _nextMessageId(),
        conversationId: conversationId,
        senderId: currentUser.id,
        type: ChatMessageType.voice,
        sentAt: DateTime.now(),
        status: ChatMessageDeliveryStatus.sending,
        mediaLabel: attachment.fileName,
        mediaPath: persistedPath,
        voiceDuration: attachment.duration,
        recipientCount: _recipientCountForConversation(conversationId),
      ),
    );
  }

  Future<void> _sendOutgoingMessage(ChatMessage message) async {
    final conversationId = message.conversationId;
    _appendMessage(conversationId, message);
    _refreshConversationFromLatestMessage(conversationId, clearDraft: true);

    await Future<void>.delayed(const Duration(milliseconds: 450));

    _replaceMessage(
      conversationId,
      message.id,
      (current) => current.copyWith(status: ChatMessageDeliveryStatus.sent),
    );

    _scheduleReadReceiptProgress(conversationId, message.id);
    _scheduleAutoReply(conversationId, outgoingMessage: message);
  }

  void _scheduleReadReceiptProgress(String conversationId, String messageId) {
    Future<void>.delayed(const Duration(seconds: 2), () {
      final conversation = _conversationById(conversationId);
      if (conversation == null) {
        return;
      }

      _replaceMessage(conversationId, messageId, (message) {
        if (message.senderId != currentUser.id ||
            message.status != ChatMessageDeliveryStatus.sent) {
          return message;
        }

        final targetReadCount = conversation.type == ConversationType.group
            ? (message.recipientCount / 2).ceil().clamp(
                1,
                message.recipientCount,
              )
            : 1;

        return message.copyWith(readCount: targetReadCount);
      });
    });
  }

  void _seedUsers() {
    _users
      ..[currentUser.id] = currentUser
      ..addAll(<String, ChatUser>{
        'marcus': const ChatUser(
          id: 'marcus',
          name: 'Marcus Thorne',
          avatarLabel: 'M',
          avatarColor: Color(0xFF205E72),
        ),
        'elena': const ChatUser(
          id: 'elena',
          name: 'Elena Rodriguez',
          avatarLabel: 'E',
          avatarColor: Color(0xFF7A4C65),
        ),
        'julian': const ChatUser(
          id: 'julian',
          name: 'Julian',
          avatarLabel: 'J',
          avatarColor: Color(0xFF386641),
        ),
        'arthur': const ChatUser(
          id: 'arthur',
          name: 'Arthur Vance',
          avatarLabel: 'A',
          avatarColor: Color(0xFF52796F),
        ),
        'sasha': const ChatUser(
          id: 'sasha',
          name: 'Sasha Grey',
          avatarLabel: 'S',
          avatarColor: Color(0xFF8D5CF6),
        ),
      });
  }

  void _seedConversations() {
    final now = DateTime.now();
    final januaryTwelve = DateTime(now.year, 1, 12, 9, 10);
    final januaryTen = DateTime(now.year, 1, 10, 20, 31);

    _messagesByConversation
      ..clear()
      ..['c_1001'] = <ChatMessage>[
        ChatMessage(
          id: 'm_10001',
          conversationId: 'c_1001',
          senderId: 'marcus',
          type: ChatMessageType.text,
          sentAt: DateTime(now.year, now.month, now.day, 10, 42),
          text: '你看到新圣殿项目的最终建筑渲染图了吗？我觉得色调分层效果非常完美。',
        ),
        ChatMessage(
          id: 'm_10002',
          conversationId: 'c_1001',
          senderId: currentUser.id,
          type: ChatMessageType.text,
          sentAt: DateTime(now.year, now.month, now.day, 10, 44),
          text: '我刚刚看过了！“无缝”规则在大厅的应用让空间感变得非常有呼吸感。',
          readCount: 0,
          recipientCount: 1,
        ),
        ChatMessage(
          id: 'm_10003',
          conversationId: 'c_1001',
          senderId: 'marcus',
          type: ChatMessageType.text,
          sentAt: DateTime(now.year, now.month, now.day, 10, 45),
          text: '没错。这就是我们想要追求的“建筑耳语”。',
        ),
        ChatMessage(
          id: 'm_10004',
          conversationId: 'c_1001',
          senderId: 'marcus',
          type: ChatMessageType.text,
          sentAt: DateTime(now.year, now.month, now.day, 10, 45, 20),
          text: '我们下午 2 点还要见面确定调色板吗？我想确保主容器绿色足够亮眼。',
        ),
        ChatMessage(
          id: 'm_10005',
          conversationId: 'c_1001',
          senderId: currentUser.id,
          type: ChatMessageType.image,
          sentAt: DateTime(now.year, now.month, now.day, 10, 46, 5),
          mediaLabel: '建筑渲染图',
          readCount: 0,
          recipientCount: 1,
        ),
        ChatMessage(
          id: 'm_10006',
          conversationId: 'c_1001',
          senderId: 'marcus',
          type: ChatMessageType.voice,
          sentAt: DateTime(now.year, now.month, now.day, 10, 46, 22),
          voiceDuration: const Duration(milliseconds: 8200),
        ),
      ]
      ..['c_1002'] = <ChatMessage>[
        ChatMessage(
          id: 'm_20001',
          conversationId: 'c_1002',
          senderId: currentUser.id,
          type: ChatMessageType.text,
          sentAt: now.subtract(const Duration(days: 1, hours: 2)),
          text: '画廊邀请函我已经收到了。',
          readCount: 1,
          recipientCount: 1,
        ),
        ChatMessage(
          id: 'm_20002',
          conversationId: 'c_1002',
          senderId: 'elena',
          type: ChatMessageType.text,
          sentAt: DateTime(now.year, now.month, now.day - 1, 19, 20),
          text: '很高兴叙旧！周五的画廊开幕式见。',
        ),
      ]
      ..['c_1003'] = <ChatMessage>[
        ChatMessage(
          id: 'm_30001',
          conversationId: 'c_1003',
          senderId: currentUser.id,
          type: ChatMessageType.text,
          sentAt: now.subtract(const Duration(days: 4, hours: 5)),
          text: '我整理了一套新的空间质感参考。',
          readCount: 3,
          recipientCount: 6,
        ),
        ChatMessage(
          id: 'm_30002',
          conversationId: 'c_1003',
          senderId: 'julian',
          type: ChatMessageType.text,
          sentAt: DateTime(now.year, now.month, now.day - 2, 14, 18),
          text: '看看我发现的这些新的玻璃拟态纹理。',
        ),
      ]
      ..['c_1004'] = <ChatMessage>[
        ChatMessage(
          id: 'm_40001',
          conversationId: 'c_1004',
          senderId: currentUser.id,
          type: ChatMessageType.text,
          sentAt: januaryTwelve.subtract(const Duration(hours: 1, minutes: 30)),
          text: '合同签字我已经处理完了。',
          readCount: 1,
          recipientCount: 1,
        ),
        ChatMessage(
          id: 'm_40002',
          conversationId: 'c_1004',
          senderId: 'arthur',
          type: ChatMessageType.text,
          sentAt: januaryTwelve,
          text: '合同已签署并送达办公室。',
        ),
      ]
      ..['c_1005'] = <ChatMessage>[
        ChatMessage(
          id: 'm_50001',
          conversationId: 'c_1005',
          senderId: currentUser.id,
          type: ChatMessageType.image,
          sentAt: januaryTen.subtract(const Duration(minutes: 2)),
          mediaLabel: '晚宴礼服细节',
          readCount: 0,
          recipientCount: 1,
        ),
        ChatMessage(
          id: 'm_50002',
          conversationId: 'c_1005',
          senderId: 'sasha',
          type: ChatMessageType.image,
          sentAt: januaryTen,
          mediaLabel: '氛围照片',
        ),
      ];

    _conversations
      ..clear()
      ..addAll(<ConversationSummary>[
        _buildConversationSummary(
          id: 'c_1001',
          title: 'Marcus Thorne',
          type: ConversationType.direct,
          avatarLabel: 'M',
          avatarColor: const Color(0xFF205E72),
          unreadCount: 2,
          isPinned: false,
          isMuted: false,
          isOnline: true,
          isEncrypted: true,
          showReadReceipts: false,
          memberCount: 2,
        ),
        _buildConversationSummary(
          id: 'c_1002',
          title: 'Elena Rodriguez',
          type: ConversationType.direct,
          avatarLabel: 'E',
          avatarColor: const Color(0xFF7A4C65),
          unreadCount: 0,
          isPinned: false,
          isMuted: false,
          isOnline: false,
          isEncrypted: false,
          showReadReceipts: false,
          memberCount: 2,
        ),
        _buildConversationSummary(
          id: 'c_1003',
          title: '设计庇护所集体',
          type: ConversationType.group,
          avatarLabel: '设',
          avatarColor: const Color(0xFF6DA06F),
          unreadCount: 0,
          isPinned: true,
          isMuted: false,
          isOnline: false,
          isEncrypted: false,
          showReadReceipts: true,
          memberCount: 7,
        ),
        _buildConversationSummary(
          id: 'c_1004',
          title: 'Arthur Vance',
          type: ConversationType.direct,
          avatarLabel: 'A',
          avatarColor: const Color(0xFF52796F),
          unreadCount: 0,
          isPinned: false,
          isMuted: false,
          isOnline: false,
          isEncrypted: true,
          showReadReceipts: false,
          memberCount: 2,
        ),
        _buildConversationSummary(
          id: 'c_1005',
          title: 'Sasha Grey',
          type: ConversationType.direct,
          avatarLabel: 'S',
          avatarColor: const Color(0xFF8D5CF6),
          unreadCount: 0,
          isPinned: false,
          isMuted: true,
          isOnline: false,
          isEncrypted: false,
          showReadReceipts: false,
          memberCount: 2,
        ),
      ]);
  }

  void _restoreSnapshot(LocalImPersistenceSnapshot snapshot) {
    _conversations
      ..clear()
      ..addAll(
        snapshot.conversations
            .map((item) => item.copyWith(isTyping: false, typingUserName: null))
            .toList(),
      );
    _messagesByConversation
      ..clear()
      ..addAll(
        snapshot.messagesByConversation.map(
          (key, value) => MapEntry(key, List<ChatMessage>.from(value)),
        ),
      );
    _messageSequence = snapshot.messageSequence;
  }

  ConversationSummary _buildConversationSummary({
    required String id,
    required String title,
    required ConversationType type,
    required String avatarLabel,
    required Color avatarColor,
    required int unreadCount,
    required bool isPinned,
    required bool isMuted,
    required bool isOnline,
    required bool isEncrypted,
    required bool showReadReceipts,
    required int memberCount,
    String? draftText,
  }) {
    final lastMessage = _messagesByConversation[id]!.last;
    return ConversationSummary(
      id: id,
      title: title,
      type: type,
      avatarLabel: avatarLabel,
      avatarColor: avatarColor,
      lastMessagePreview: lastMessage.previewText,
      lastMessageSenderName: type == ConversationType.group
          ? _users[lastMessage.senderId]?.name
          : null,
      lastMessageAt: lastMessage.sentAt,
      unreadCount: unreadCount,
      isPinned: isPinned,
      isMuted: isMuted,
      isOnline: isOnline,
      isEncrypted: isEncrypted,
      showReadReceipts: showReadReceipts,
      memberCount: memberCount,
      draftText: draftText,
    );
  }

  void _appendMessage(String conversationId, ChatMessage message) {
    final messages = _messagesByConversation.putIfAbsent(
      conversationId,
      () => <ChatMessage>[],
    );
    messages.add(message);
    _emitMessages(conversationId);
    _schedulePersist();
  }

  void _appendIncomingTextMessage({
    required String conversationId,
    required String senderId,
    required String text,
  }) {
    final conversation = _conversationById(conversationId);
    if (conversation == null) {
      return;
    }

    final incomingMessage = ChatMessage(
      id: _nextMessageId(),
      conversationId: conversationId,
      senderId: senderId,
      type: ChatMessageType.text,
      sentAt: DateTime.now(),
      text: text,
    );
    _appendMessage(conversationId, incomingMessage);

    final isActiveConversation = _activeConversationId == conversationId;
    final senderName = conversation.type == ConversationType.group
        ? _users[senderId]?.name
        : null;

    _replaceConversation(
      conversation.copyWith(
        lastMessagePreview: incomingMessage.previewText,
        lastMessageSenderName: senderName,
        lastMessageAt: incomingMessage.sentAt,
        unreadCount: isActiveConversation ? 0 : conversation.unreadCount + 1,
        isTyping: false,
        typingUserName: null,
        draftText: null,
      ),
    );
  }

  void _replaceMessage(
    String conversationId,
    String messageId,
    ChatMessage Function(ChatMessage current) transform,
  ) {
    final messages = _messagesByConversation[conversationId];
    if (messages == null) {
      return;
    }

    final index = messages.indexWhere((item) => item.id == messageId);
    if (index == -1) {
      return;
    }

    messages[index] = transform(messages[index]);
    _emitMessages(conversationId);
    _refreshConversationFromLatestMessage(conversationId);
    _schedulePersist();
  }

  void _refreshConversationFromLatestMessage(
    String conversationId, {
    bool clearDraft = false,
  }) {
    final conversation = _conversationById(conversationId);
    final latestMessage = _latestMessage(conversationId);
    if (conversation == null || latestMessage == null) {
      return;
    }

    final senderName = conversation.type == ConversationType.group
        ? _users[latestMessage.senderId]?.name
        : null;

    _replaceConversation(
      conversation.copyWith(
        lastMessagePreview: latestMessage.previewText,
        lastMessageSenderName: senderName,
        lastMessageAt: latestMessage.sentAt,
        draftText: clearDraft ? null : conversation.draftText,
      ),
    );
  }

  void _replaceConversation(ConversationSummary updated) {
    final index = _conversations.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      return;
    }

    _conversations[index] = updated;
    _emitConversation(updated.id);
    _emitConversationSummaries();
    _schedulePersist();
  }

  ConversationSummary? _conversationById(String id) {
    for (final conversation in _conversations) {
      if (conversation.id == id) {
        return conversation;
      }
    }
    return null;
  }

  ChatMessage? _latestMessage(String conversationId) {
    final messages = _messagesByConversation[conversationId];
    if (messages == null || messages.isEmpty) {
      return null;
    }
    return messages.last;
  }

  int _recipientCountForConversation(String conversationId) {
    final conversation = _conversationById(conversationId);
    if (conversation == null) {
      return 1;
    }
    final recipients = conversation.memberCount - 1;
    return recipients <= 0 ? 1 : recipients;
  }

  void _emitConversationSummaries() {
    final items = List<ConversationSummary>.from(_conversations)
      ..sort((left, right) {
        if (left.isPinned != right.isPinned) {
          return left.isPinned ? -1 : 1;
        }
        return right.lastMessageAt.compareTo(left.lastMessageAt);
      });

    _conversationListController.add(
      List<ConversationSummary>.unmodifiable(items),
    );
  }

  void _emitConversation(String conversationId) {
    final controller = _conversationControllers[conversationId];
    if (controller == null) {
      return;
    }

    controller.add(_conversationById(conversationId));
  }

  void _emitMessages(String conversationId) {
    final controller = _messageControllers[conversationId];
    if (controller == null) {
      return;
    }

    final messages =
        _messagesByConversation[conversationId] ?? const <ChatMessage>[];
    controller.add(List<ChatMessage>.unmodifiable(messages));
  }

  String _nextMessageId() {
    _messageSequence += 1;
    return 'm$_messageSequence';
  }

  void _scheduleAutoReply(
    String conversationId, {
    required ChatMessage outgoingMessage,
  }) {
    if (!_enableSimulation ||
        _pendingIncomingTimers.containsKey(conversationId)) {
      return;
    }

    final senderId = _pickSenderForConversation(conversationId);
    if (senderId == null) {
      return;
    }

    _setTypingState(
      conversationId,
      isTyping: true,
      typingUserName: _users[senderId]?.name,
    );

    final delay = Duration(milliseconds: 1600 + _random.nextInt(1800));
    _pendingIncomingTimers[conversationId] = Timer(delay, () {
      _pendingIncomingTimers.remove(conversationId);
      _appendIncomingTextMessage(
        conversationId: conversationId,
        senderId: senderId,
        text: _replyTextForConversation(
          conversationId,
          outgoingMessage: outgoingMessage,
        ),
      );
    });
  }

  void _startBackgroundSimulation() {
    if (!_enableSimulation) {
      return;
    }
    _scheduleBackgroundSimulationTick();
  }

  void _scheduleBackgroundSimulationTick() {
    final nextDelay = Duration(seconds: 14 + _random.nextInt(10));
    _backgroundSimulationTimer?.cancel();
    _backgroundSimulationTimer = Timer(nextDelay, () {
      _simulateBackgroundIncomingMessage();
      _scheduleBackgroundSimulationTick();
    });
  }

  void _simulateBackgroundIncomingMessage() {
    final candidates = _conversations
        .where((conversation) => conversation.id != _activeConversationId)
        .where(
          (conversation) =>
              !_pendingIncomingTimers.containsKey(conversation.id),
        )
        .toList();
    if (candidates.isEmpty) {
      return;
    }

    final conversation = candidates[_random.nextInt(candidates.length)];
    final senderId = _pickSenderForConversation(conversation.id);
    if (senderId == null) {
      return;
    }

    _setTypingState(
      conversation.id,
      isTyping: true,
      typingUserName: _users[senderId]?.name,
    );

    final delay = Duration(milliseconds: 1800 + _random.nextInt(2200));
    _pendingIncomingTimers[conversation.id] = Timer(delay, () {
      _pendingIncomingTimers.remove(conversation.id);
      _appendIncomingTextMessage(
        conversationId: conversation.id,
        senderId: senderId,
        text: _backgroundTextForConversation(conversation.id),
      );
    });
  }

  void _setTypingState(
    String conversationId, {
    required bool isTyping,
    String? typingUserName,
  }) {
    final conversation = _conversationById(conversationId);
    if (conversation == null) {
      return;
    }

    final normalizedTypingUser = isTyping ? typingUserName : null;
    if (conversation.isTyping == isTyping &&
        conversation.typingUserName == normalizedTypingUser) {
      return;
    }

    _replaceConversation(
      conversation.copyWith(
        isTyping: isTyping,
        typingUserName: normalizedTypingUser,
      ),
    );
  }

  String? _pickSenderForConversation(String conversationId) {
    final messages = _messagesByConversation[conversationId];
    if (messages == null || messages.isEmpty) {
      return null;
    }

    final participantIds = messages
        .map((message) => message.senderId)
        .where((senderId) => senderId != currentUser.id)
        .toSet()
        .toList();
    if (participantIds.isEmpty) {
      return null;
    }

    return participantIds[_random.nextInt(participantIds.length)];
  }

  String _replyTextForConversation(
    String conversationId, {
    required ChatMessage outgoingMessage,
  }) {
    switch (outgoingMessage.type) {
      case ChatMessageType.image:
        return '图片我收到了，我这边已经看过。';
      case ChatMessageType.voice:
        return '语音听到了，等我整理一下再回你。';
      case ChatMessageType.text:
        return _nextTemplate(conversationId, _conversationReplyTemplates);
    }
  }

  String _backgroundTextForConversation(String conversationId) {
    return _nextTemplate(conversationId, _backgroundTemplates);
  }

  String _nextTemplate(
    String conversationId,
    Map<String, List<String>> templates,
  ) {
    final pool = templates[conversationId];
    if (pool == null || pool.isEmpty) {
      return '收到，这边同步跟进。';
    }

    final nextIndex = _replyCursorByConversation[conversationId] ?? 0;
    _replyCursorByConversation[conversationId] = nextIndex + 1;
    return pool[nextIndex % pool.length];
  }

  void _schedulePersist() {
    if (_persistenceStore == null) {
      return;
    }

    _saveQueue = _saveQueue.catchError((_) {}).then((_) => _persistNow());
  }

  Future<void> _persistNow() async {
    final store = _persistenceStore;
    if (store == null) {
      return;
    }

    await store.save(
      LocalImPersistenceSnapshot(
        conversations: List<ConversationSummary>.from(_conversations),
        messagesByConversation: _messagesByConversation.map(
          (key, value) => MapEntry(key, List<ChatMessage>.from(value)),
        ),
        messageSequence: _messageSequence,
      ),
    );
  }
}
