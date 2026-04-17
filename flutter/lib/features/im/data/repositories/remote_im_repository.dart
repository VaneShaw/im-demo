import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../app/dependencies/app_runtime_config.dart';
import '../../../../core/network/app_api_client.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/chat_user.dart';
import '../../domain/models/conversation_summary.dart';
import '../../domain/models/image_attachment.dart';
import '../../domain/models/voice_attachment.dart';
import '../../domain/repositories/im_repository.dart';

class RemoteImRepository implements ImRepository {
  RemoteImRepository._({
    required AppApiClient apiClient,
    required AppRuntimeConfig runtimeConfig,
  }) : _apiClient = apiClient,
       _runtimeConfig = runtimeConfig,
       _currentUser = ChatUser(
         id: runtimeConfig.currentUserId,
         name: '我',
         avatarLabel: '我',
         avatarColor: _colorFromSeed(runtimeConfig.currentUserId),
       ) {
    _users[_currentUser.id] = _currentUser;
  }

  static Future<RemoteImRepository> bootstrap({
    required AppApiClient apiClient,
    required AppRuntimeConfig runtimeConfig,
  }) async {
    final repository = RemoteImRepository._(
      apiClient: apiClient,
      runtimeConfig: runtimeConfig,
    );
    await repository._bootstrap();
    return repository;
  }

  final AppApiClient _apiClient;
  final AppRuntimeConfig _runtimeConfig;

  final Map<String, ChatUser> _users = <String, ChatUser>{};
  final List<ConversationSummary> _conversations = <ConversationSummary>[];
  final Map<String, List<ChatMessage>> _messagesByConversation =
      <String, List<ChatMessage>>{};
  final Map<String, String> _counterpartyUserIdByConversation =
      <String, String>{};
  final StreamController<List<ConversationSummary>>
  _conversationListController =
      StreamController<List<ConversationSummary>>.broadcast();
  final Map<String, StreamController<ConversationSummary?>>
  _conversationControllers = <String, StreamController<ConversationSummary?>>{};
  final Map<String, StreamController<List<ChatMessage>>> _messageControllers =
      <String, StreamController<List<ChatMessage>>>{};
  final Set<String> _loadingConversationDetails = <String>{};
  final Set<String> _loadedConversationDetails = <String>{};
  final Set<String> _loadingMessages = <String>{};
  final Set<String> _loadedMessages = <String>{};

  late ChatUser _currentUser;
  WebSocket? _socket;
  StreamSubscription<dynamic>? _socketSubscription;
  Timer? _heartbeatTimer;
  Timer? _pongTimeoutTimer;
  Timer? _reconnectTimer;
  String? _activeConversationId;
  int _reconnectAttempt = 0;

  @override
  ChatUser get currentUser => _currentUser;

  Future<void> _bootstrap() async {
    await _loadCurrentUserProfile();
    await _reloadConversations();
    unawaited(_connectWebSocket());
  }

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
    Future<void>.microtask(() {
      _emitConversation(conversationId);
      unawaited(_ensureConversationDetailLoaded(conversationId));
    });
    return controller.stream;
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    final controller = _messageControllers.putIfAbsent(
      conversationId,
      () => StreamController<List<ChatMessage>>.broadcast(),
    );
    Future<void>.microtask(() {
      _emitMessages(conversationId);
      unawaited(_ensureMessagesLoaded(conversationId));
    });
    return controller.stream;
  }

  @override
  void setActiveConversation(String? conversationId) {
    _activeConversationId = conversationId;
    if (conversationId == null) {
      return;
    }

    unawaited(() async {
      await _ensureMessagesLoaded(conversationId);
      await markConversationRead(conversationId);
    }());
  }

  @override
  Future<void> markConversationRead(String conversationId) async {
    if (!_loadedMessages.contains(conversationId)) {
      await _ensureMessagesLoaded(conversationId);
    }

    final messages = _messagesByConversation[conversationId];
    if (messages == null || messages.isEmpty) {
      return;
    }

    var lastReadSequence = 0;
    for (final message in messages) {
      final sequence = message.sequence;
      if (sequence != null && sequence > lastReadSequence) {
        lastReadSequence = sequence;
      }
    }
    if (lastReadSequence <= 0) {
      return;
    }

    try {
      final data = await _apiClient.post(
        '/conversations/$conversationId/read',
        body: <String, Object>{'last_read_seq': lastReadSequence},
      );
      final payload = data is Map<String, dynamic>
          ? data
          : const <String, dynamic>{};
      final unreadCount = (payload['unread_count'] as num?)?.toInt() ?? 0;
      final conversation = _conversationById(conversationId);
      if (conversation != null) {
        _replaceConversation(conversation.copyWith(unreadCount: unreadCount));
      }
    } on AppApiException catch (error) {
      debugPrint('markConversationRead failed: $error');
    } on SocketException catch (error) {
      debugPrint('markConversationRead failed: $error');
    }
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
  Future<void> sendTextMessage(String conversationId, String text) async {
    final normalizedText = text.trim();
    if (normalizedText.isEmpty) {
      return;
    }

    final clientMessageId = _nextClientMessageId();
    final message = ChatMessage(
      id: 'local_$clientMessageId',
      clientMessageId: clientMessageId,
      conversationId: conversationId,
      senderId: currentUser.id,
      type: ChatMessageType.text,
      sentAt: DateTime.now(),
      status: ChatMessageDeliveryStatus.sending,
      text: normalizedText,
      recipientCount: _recipientCountForConversation(conversationId),
    );

    _appendMessage(conversationId, message);
    _refreshConversationFromLatestMessage(conversationId, clearDraft: true);

    await _submitTextMessage(
      conversationId: conversationId,
      clientMessageId: clientMessageId,
      text: normalizedText,
    );
  }

  @override
  Future<void> retryTextMessage(ChatMessage message) async {
    final text = message.text?.trim();
    final clientMessageId = message.clientMessageId;
    if (message.type != ChatMessageType.text ||
        text == null ||
        text.isEmpty ||
        clientMessageId == null ||
        clientMessageId.isEmpty) {
      return;
    }

    _replaceMessageByClientMessageId(message.conversationId, clientMessageId, (
      current,
    ) {
      return current.copyWith(
        sentAt: DateTime.now(),
        status: ChatMessageDeliveryStatus.sending,
      );
    });

    await _submitTextMessage(
      conversationId: message.conversationId,
      clientMessageId: clientMessageId,
      text: text,
    );
  }

  Future<void> _submitTextMessage({
    required String conversationId,
    required String clientMessageId,
    required String text,
  }) async {
    try {
      final data = await _apiClient.post(
        '/messages/text',
        body: <String, Object>{
          'client_msg_id': clientMessageId,
          'conversation_id': conversationId,
          'text': text,
        },
      );
      final payload = data is Map<String, dynamic>
          ? data
          : const <String, dynamic>{};
      _applyAcknowledgement(
        conversationId: conversationId,
        clientMessageId: clientMessageId,
        messageId: payload['message_id']?.toString(),
        sequence: (payload['seq'] as num?)?.toInt(),
        sentAt: _parseDateTime(payload['sent_at']),
      );
    } on AppApiException catch (error) {
      debugPrint('sendTextMessage failed: $error');
      _markMessageFailed(conversationId, clientMessageId);
      rethrow;
    } on SocketException catch (error) {
      debugPrint('sendTextMessage failed: $error');
      _markMessageFailed(conversationId, clientMessageId);
      rethrow;
    }
  }

  @override
  Future<void> sendImageMessage(
    String conversationId, {
    required ImageAttachment attachment,
  }) {
    throw UnsupportedError('远端图片消息发送尚未接入。');
  }

  @override
  Future<void> sendVoiceMessage(
    String conversationId, {
    required VoiceAttachment attachment,
  }) {
    throw UnsupportedError('远端语音消息发送尚未接入。');
  }

  Future<void> _loadCurrentUserProfile() async {
    try {
      final data = await _apiClient.get('/me/profile');
      final payload = data is Map<String, dynamic>
          ? data
          : const <String, dynamic>{};
      final displayName = payload['display_name']?.toString();
      final avatarUrl = payload['avatar_url']?.toString();
      final avatarLabel = _avatarLabelForTitle(
        payload['display_name']?.toString() ?? '我',
      );

      _currentUser = ChatUser(
        id: payload['user_id']?.toString() ?? _runtimeConfig.currentUserId,
        name: displayName == null || displayName.trim().isEmpty
            ? '我'
            : displayName,
        avatarLabel: avatarLabel,
        avatarColor: _colorFromSeed(payload['user_id']?.toString() ?? 'me'),
        avatarUrl: avatarUrl,
      );
      _users[_currentUser.id] = _currentUser;
    } on AppApiException catch (error) {
      debugPrint('loadCurrentUserProfile failed: $error');
    } on SocketException catch (error) {
      debugPrint('loadCurrentUserProfile failed: $error');
    }
  }

  Future<void> _reloadConversations() async {
    try {
      final data = await _apiClient.get('/conversations');
      final payload = data is Map<String, dynamic>
          ? data
          : const <String, dynamic>{};
      final items = payload['items'] is List<dynamic>
          ? payload['items'] as List<dynamic>
          : const <dynamic>[];
      final existingById = <String, ConversationSummary>{
        for (final conversation in _conversations)
          conversation.id: conversation,
      };

      final nextConversations = items
          .map((item) => _decodeConversationSummary(item))
          .whereType<ConversationSummary>()
          .map(
            (summary) => _mergeConversation(existingById[summary.id], summary),
          )
          .toList(growable: false);

      _conversations
        ..clear()
        ..addAll(nextConversations);
      _emitConversationSummaries();
      for (final conversation in nextConversations) {
        _emitConversation(conversation.id);
      }
    } on AppApiException catch (error) {
      debugPrint('reloadConversations failed: $error');
    } on SocketException catch (error) {
      debugPrint('reloadConversations failed: $error');
    }
  }

  Future<void> _ensureConversationDetailLoaded(String conversationId) async {
    if (_loadedConversationDetails.contains(conversationId) ||
        _loadingConversationDetails.contains(conversationId)) {
      return;
    }

    _loadingConversationDetails.add(conversationId);
    try {
      final data = await _apiClient.get('/conversations/$conversationId');
      final payload = data is Map<String, dynamic>
          ? data
          : const <String, dynamic>{};
      final detail = _decodeConversationDetail(payload);
      final existing = _conversationById(conversationId);
      _upsertConversation(_mergeConversation(existing, detail));
      _loadedConversationDetails.add(conversationId);
    } on AppApiException catch (error) {
      debugPrint('ensureConversationDetailLoaded failed: $error');
    } on SocketException catch (error) {
      debugPrint('ensureConversationDetailLoaded failed: $error');
    } finally {
      _loadingConversationDetails.remove(conversationId);
    }
  }

  Future<void> _ensureMessagesLoaded(
    String conversationId, {
    bool force = false,
  }) async {
    if (!force &&
        (_loadedMessages.contains(conversationId) ||
            _loadingMessages.contains(conversationId))) {
      return;
    }

    _loadingMessages.add(conversationId);
    try {
      final data = await _apiClient.get(
        '/conversations/$conversationId/messages',
      );
      final payload = data is Map<String, dynamic>
          ? data
          : const <String, dynamic>{};
      final items = payload['items'] is List<dynamic>
          ? payload['items'] as List<dynamic>
          : const <dynamic>[];
      final serverMessages =
          items
              .map((item) => _decodeMessage(item))
              .whereType<ChatMessage>()
              .toList()
            ..sort(_compareMessages);
      final messages = _mergeLocalPendingMessages(
        conversationId: conversationId,
        serverMessages: serverMessages,
      );

      _messagesByConversation[conversationId] = messages;
      _loadedMessages.add(conversationId);

      for (final message in messages) {
        _trackConversationParticipant(
          conversationId: conversationId,
          senderId: message.senderId,
        );
      }

      _refreshConversationFromLatestMessage(conversationId);
      _emitMessages(conversationId);

      if (_activeConversationId == conversationId) {
        unawaited(markConversationRead(conversationId));
      }
    } on AppApiException catch (error) {
      debugPrint('ensureMessagesLoaded failed: $error');
    } on SocketException catch (error) {
      debugPrint('ensureMessagesLoaded failed: $error');
    } finally {
      _loadingMessages.remove(conversationId);
    }
  }

  List<ChatMessage> _mergeLocalPendingMessages({
    required String conversationId,
    required List<ChatMessage> serverMessages,
  }) {
    final merged = List<ChatMessage>.from(serverMessages);
    final localMessages = _messagesByConversation[conversationId];
    if (localMessages == null || localMessages.isEmpty) {
      return merged;
    }

    for (final message in localMessages) {
      if (!_shouldRetainLocalMessage(message) ||
          _findMessageIndex(merged, message) != -1) {
        continue;
      }
      merged.add(message);
    }

    merged.sort(_compareMessages);
    return merged;
  }

  ConversationSummary? _decodeConversationSummary(Object? raw) {
    final json = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final id = json['conversation_id']?.toString();
    if (id == null || id.isEmpty) {
      return null;
    }

    final title = json['title']?.toString() ?? '';
    final type = _parseConversationType(json['type']?.toString());
    final avatarLabel = _avatarLabelFromJson(
      json['avatar_text'],
      fallbackTitle: title,
    );

    return ConversationSummary(
      id: id,
      title: title,
      type: type,
      avatarLabel: avatarLabel,
      avatarColor: _colorFromSeed(id),
      avatarUrl: json['avatar_url']?.toString(),
      lastMessagePreview: json['last_message_preview']?.toString() ?? '',
      lastMessageSenderName: json['last_message_sender_name']?.toString(),
      lastMessageAt: _parseDateTime(json['last_message_at']) ?? DateTime.now(),
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      isPinned: json['is_pinned'] as bool? ?? false,
      isMuted: json['is_muted'] as bool? ?? false,
      isOnline: _isOnlineStatus(json['presence_status']?.toString()),
      isEncrypted: false,
      showReadReceipts: false,
      memberCount: type == ConversationType.group ? 3 : 2,
    );
  }

  ConversationSummary _decodeConversationDetail(Map<String, dynamic> json) {
    final id = json['conversation_id']?.toString() ?? '';
    final type = _parseConversationType(json['type']?.toString());
    final settings = json['settings'] is Map<String, dynamic>
        ? json['settings'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final title = json['title']?.toString() ?? '';

    return ConversationSummary(
      id: id,
      title: title,
      type: type,
      avatarLabel: _avatarLabelFromJson(
        json['avatar_text'],
        fallbackTitle: title,
      ),
      avatarColor: _colorFromSeed(id),
      avatarUrl: json['avatar_url']?.toString(),
      lastMessagePreview: _conversationById(id)?.lastMessagePreview ?? '',
      lastMessageSenderName: _conversationById(id)?.lastMessageSenderName,
      lastMessageAt: _conversationById(id)?.lastMessageAt ?? DateTime.now(),
      unreadCount: _conversationById(id)?.unreadCount ?? 0,
      isPinned: settings['is_pinned'] as bool? ?? false,
      isMuted: settings['is_muted'] as bool? ?? false,
      isOnline: _isOnlineStatus(json['presence_status']?.toString()),
      isEncrypted: json['encrypted'] as bool? ?? false,
      showReadReceipts: settings['show_read_receipt'] as bool? ?? false,
      memberCount: (json['member_count'] as num?)?.toInt() ?? 2,
    );
  }

  ChatMessage? _decodeMessage(Object? raw) {
    final json = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final id = json['message_id']?.toString();
    final conversationId = json['conversation_id']?.toString();
    final senderId = json['sender_user_id']?.toString();
    if (id == null || conversationId == null || senderId == null) {
      return null;
    }

    final type = _parseMessageType(json['message_type']?.toString());
    final content = json['content'] is Map<String, dynamic>
        ? json['content'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final text = switch (type) {
      ChatMessageType.text => _decodeTextContent(content),
      _ => null,
    };
    final voiceDuration = switch (type) {
      ChatMessageType.voice => Duration(
        milliseconds: _decodeDurationMilliseconds(content),
      ),
      _ => Duration.zero,
    };

    return ChatMessage(
      id: id,
      clientMessageId: json['client_msg_id']?.toString(),
      sequence: (json['seq'] as num?)?.toInt(),
      conversationId: conversationId,
      senderId: senderId,
      type: type,
      sentAt: _parseDateTime(json['sent_at']) ?? DateTime.now(),
      status: _parseMessageStatus(json['send_status']?.toString()),
      text: text,
      mediaLabel: _decodeMediaLabel(content, type),
      voiceDuration: voiceDuration,
      recipientCount: _recipientCountForConversation(conversationId),
    );
  }

  ConversationSummary _mergeConversation(
    ConversationSummary? current,
    ConversationSummary incoming,
  ) {
    if (current == null) {
      return incoming;
    }

    return current.copyWith(
      title: incoming.title,
      avatarLabel: incoming.avatarLabel,
      avatarColor: incoming.avatarColor,
      avatarUrl: incoming.avatarUrl,
      lastMessagePreview: incoming.lastMessagePreview,
      lastMessageAt: incoming.lastMessageAt,
      unreadCount: incoming.unreadCount,
      isPinned: incoming.isPinned,
      isMuted: incoming.isMuted,
      isOnline: incoming.isOnline,
      isEncrypted: incoming.isEncrypted || current.isEncrypted,
      showReadReceipts: incoming.showReadReceipts || current.showReadReceipts,
      memberCount: incoming.memberCount > 0
          ? incoming.memberCount
          : current.memberCount,
      lastMessageSenderName: incoming.lastMessageSenderName,
    );
  }

  Future<void> _connectWebSocket() async {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _socketSubscription?.cancel();
    _socketSubscription = null;
    await _socket?.close();
    _socket = null;
    _stopHeartbeat();

    final uri = _buildWebSocketUri();
    try {
      final socket = await WebSocket.connect(uri.toString());
      _socket = socket;
      _reconnectAttempt = 0;
      _socketSubscription = socket.listen(
        _handleSocketEvent,
        onDone: _handleSocketDisconnected,
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('websocket error: $error');
          _handleSocketDisconnected();
        },
      );
      _startHeartbeat();
      unawaited(_reloadConversations());
      final activeConversationId = _activeConversationId;
      if (activeConversationId != null) {
        unawaited(_ensureMessagesLoaded(activeConversationId, force: true));
      }
    } on SocketException catch (error) {
      debugPrint('connectWebSocket failed: $error');
      _scheduleReconnect();
    } on WebSocketException catch (error) {
      debugPrint('connectWebSocket failed: $error');
      _scheduleReconnect();
    }
  }

  Uri _buildWebSocketUri() {
    final uri = Uri.parse(_runtimeConfig.wsUrl);
    final query = <String, String>{...uri.queryParameters};
    if (_runtimeConfig.accessToken.isNotEmpty) {
      query['token'] = _runtimeConfig.accessToken;
    }
    return uri.replace(queryParameters: query);
  }

  void _handleSocketEvent(dynamic rawEvent) {
    if (rawEvent is! String) {
      return;
    }

    Object? decoded;
    try {
      decoded = jsonDecode(rawEvent);
    } on FormatException {
      return;
    }
    if (decoded is! Map<String, dynamic>) {
      return;
    }

    final event = decoded['event']?.toString();
    if (event == null || event.isEmpty) {
      return;
    }

    switch (event) {
      case 'pong':
        _handlePong();
      case 'message.new':
        _handleMessageNew(decoded['data']);
      case 'message.ack':
        _handleMessageAck(decoded['data']);
      case 'conversation.updated':
        _handleConversationUpdated(decoded['data']);
      case 'presence.changed':
        _handlePresenceChanged(decoded['data']);
    }
  }

  void _handleMessageNew(Object? rawData) {
    final data = rawData is Map<String, dynamic>
        ? rawData
        : const <String, dynamic>{};
    final conversationId = data['conversation_id']?.toString();
    final message = _decodeMessage(data['message']);
    if (conversationId == null || message == null) {
      return;
    }

    _trackConversationParticipant(
      conversationId: conversationId,
      senderId: message.senderId,
    );
    _upsertServerMessage(message);

    if (_activeConversationId == conversationId &&
        message.senderId != currentUser.id) {
      unawaited(markConversationRead(conversationId));
    }
  }

  void _handleMessageAck(Object? rawData) {
    final data = rawData is Map<String, dynamic>
        ? rawData
        : const <String, dynamic>{};
    final conversationId = data['conversation_id']?.toString();
    final clientMessageId = data['client_msg_id']?.toString();
    if (conversationId == null || clientMessageId == null) {
      return;
    }

    _applyAcknowledgement(
      conversationId: conversationId,
      clientMessageId: clientMessageId,
      messageId: data['message_id']?.toString(),
      sequence: (data['seq'] as num?)?.toInt(),
    );
  }

  void _handleConversationUpdated(Object? rawData) {
    final data = rawData is Map<String, dynamic>
        ? rawData
        : const <String, dynamic>{};
    final conversationId = data['conversation_id']?.toString();
    final conversation = conversationId == null
        ? null
        : _conversationById(conversationId);
    if (conversation == null) {
      if (conversationId != null) {
        unawaited(_ensureConversationDetailLoaded(conversationId));
      }
      return;
    }

    _replaceConversation(
      conversation.copyWith(
        lastMessagePreview:
            data['last_message_preview']?.toString() ??
            conversation.lastMessagePreview,
        lastMessageAt:
            _parseDateTime(data['last_message_at']) ??
            conversation.lastMessageAt,
        unreadCount:
            (data['unread_count'] as num?)?.toInt() ?? conversation.unreadCount,
      ),
    );
  }

  void _handlePresenceChanged(Object? rawData) {
    final data = rawData is Map<String, dynamic>
        ? rawData
        : const <String, dynamic>{};
    final userId = data['user_id']?.toString();
    if (userId == null || userId.isEmpty) {
      return;
    }

    final isOnline = _isOnlineStatus(data['status']?.toString());
    for (final conversation in List<ConversationSummary>.from(_conversations)) {
      if (conversation.type != ConversationType.direct) {
        continue;
      }
      if (_counterpartyUserIdByConversation[conversation.id] != userId) {
        continue;
      }
      _replaceConversation(conversation.copyWith(isOnline: isOnline));
    }
  }

  void _handleSocketDisconnected() {
    _stopHeartbeat();
    _socket = null;
    _socketSubscription = null;
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_reconnectTimer != null) {
      return;
    }

    final delaySeconds = min(1 << _reconnectAttempt, 30);
    _reconnectAttempt += 1;
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      _reconnectTimer = null;
      unawaited(_connectWebSocket());
    });
  }

  void _startHeartbeat() {
    _stopHeartbeat();
    _sendPing();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _sendPing();
    });
  }

  void _sendPing() {
    final socket = _socket;
    if (socket == null) {
      return;
    }

    socket.add(
      jsonEncode(<String, Object>{
        'event': 'ping',
        'ts': DateTime.now().toIso8601String(),
      }),
    );
    _pongTimeoutTimer?.cancel();
    _pongTimeoutTimer = Timer(const Duration(seconds: 60), () {
      final activeSocket = _socket;
      if (activeSocket == null) {
        return;
      }
      activeSocket.close();
    });
  }

  void _handlePong() {
    _pongTimeoutTimer?.cancel();
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _pongTimeoutTimer?.cancel();
    _pongTimeoutTimer = null;
  }

  void _upsertConversation(ConversationSummary conversation) {
    final index = _conversations.indexWhere(
      (item) => item.id == conversation.id,
    );
    if (index == -1) {
      _conversations.add(conversation);
    } else {
      _conversations[index] = conversation;
    }
    _emitConversation(conversation.id);
    _emitConversationSummaries();
  }

  void _replaceConversation(ConversationSummary updated) {
    final index = _conversations.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      _conversations.add(updated);
    } else {
      _conversations[index] = updated;
    }
    _emitConversation(updated.id);
    _emitConversationSummaries();
  }

  void _appendMessage(String conversationId, ChatMessage message) {
    final messages = _messagesByConversation.putIfAbsent(
      conversationId,
      () => <ChatMessage>[],
    );
    messages.add(message);
    messages.sort(_compareMessages);
    _emitMessages(conversationId);
  }

  void _markMessageFailed(String conversationId, String clientMessageId) {
    _replaceMessageByClientMessageId(conversationId, clientMessageId, (
      message,
    ) {
      return message.copyWith(status: ChatMessageDeliveryStatus.failed);
    });
  }

  void _applyAcknowledgement({
    required String conversationId,
    required String clientMessageId,
    String? messageId,
    int? sequence,
    DateTime? sentAt,
  }) {
    _replaceMessageByClientMessageId(conversationId, clientMessageId, (
      message,
    ) {
      return message.copyWith(
        id: messageId ?? message.id,
        clientMessageId: clientMessageId,
        sequence: sequence ?? message.sequence,
        sentAt: sentAt ?? message.sentAt,
        status: ChatMessageDeliveryStatus.sent,
      );
    });
  }

  void _replaceMessageByClientMessageId(
    String conversationId,
    String clientMessageId,
    ChatMessage Function(ChatMessage current) transform,
  ) {
    final messages = _messagesByConversation[conversationId];
    if (messages == null) {
      return;
    }

    final index = messages.indexWhere(
      (item) => item.clientMessageId == clientMessageId,
    );
    if (index == -1) {
      return;
    }

    messages[index] = transform(messages[index]);
    messages.sort(_compareMessages);
    _emitMessages(conversationId);
    _refreshConversationFromLatestMessage(conversationId);
  }

  bool _shouldRetainLocalMessage(ChatMessage message) {
    return message.senderId == currentUser.id &&
        (message.status != ChatMessageDeliveryStatus.sent ||
            message.sequence == null);
  }

  void _upsertServerMessage(ChatMessage message) {
    final conversationId = message.conversationId;
    final messages = _messagesByConversation.putIfAbsent(
      conversationId,
      () => <ChatMessage>[],
    );
    final index = _findMessageIndex(messages, message);
    final wasInserted = index == -1;

    if (wasInserted) {
      messages.add(message);
    } else {
      final current = messages[index];
      messages[index] = current.copyWith(
        id: message.id,
        clientMessageId: message.clientMessageId ?? current.clientMessageId,
        sequence: message.sequence ?? current.sequence,
        sentAt: message.sentAt,
        status: message.status,
      );
    }

    messages.sort(_compareMessages);
    _emitMessages(conversationId);

    final conversation = _conversationById(conversationId);
    if (conversation == null) {
      unawaited(_ensureConversationDetailLoaded(conversationId));
      unawaited(_reloadConversations());
      return;
    }

    final nextUnreadCount =
        message.senderId != currentUser.id &&
            _activeConversationId != conversationId &&
            wasInserted
        ? conversation.unreadCount + 1
        : (_activeConversationId == conversationId
              ? 0
              : conversation.unreadCount);

    _replaceConversation(
      conversation.copyWith(
        lastMessagePreview: messages.last.previewText,
        lastMessageSenderName: conversation.type == ConversationType.group
            ? _users[messages.last.senderId]?.name
            : null,
        lastMessageAt: messages.last.sentAt,
        unreadCount: nextUnreadCount,
        isTyping: false,
        typingUserName: null,
      ),
    );
  }

  int _findMessageIndex(List<ChatMessage> messages, ChatMessage candidate) {
    final clientMessageId = candidate.clientMessageId;
    if (clientMessageId != null && clientMessageId.isNotEmpty) {
      final byClientMessageId = messages.indexWhere(
        (item) => item.clientMessageId == clientMessageId,
      );
      if (byClientMessageId != -1) {
        return byClientMessageId;
      }
    }

    final byId = messages.indexWhere((item) => item.id == candidate.id);
    if (byId != -1) {
      return byId;
    }

    final sequence = candidate.sequence;
    if (sequence == null) {
      return -1;
    }
    return messages.indexWhere((item) => item.sequence == sequence);
  }

  void _trackConversationParticipant({
    required String conversationId,
    required String senderId,
  }) {
    if (senderId == currentUser.id) {
      return;
    }

    final conversation = _conversationById(conversationId);
    if (conversation == null) {
      return;
    }

    if (conversation.type == ConversationType.direct) {
      _counterpartyUserIdByConversation[conversationId] = senderId;
      _users.putIfAbsent(
        senderId,
        () => ChatUser(
          id: senderId,
          name: conversation.title,
          avatarLabel: conversation.avatarLabel,
          avatarColor: conversation.avatarColor,
          avatarUrl: conversation.avatarUrl,
        ),
      );
      return;
    }

    _users.putIfAbsent(
      senderId,
      () => ChatUser(
        id: senderId,
        name: senderId,
        avatarLabel: _avatarLabelForTitle(senderId),
        avatarColor: _colorFromSeed(senderId),
      ),
    );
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

    _replaceConversation(
      conversation.copyWith(
        lastMessagePreview: latestMessage.previewText,
        lastMessageSenderName: conversation.type == ConversationType.group
            ? _users[latestMessage.senderId]?.name
            : null,
        lastMessageAt: latestMessage.sentAt,
        draftText: clearDraft ? null : conversation.draftText,
      ),
    );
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

  static ConversationType _parseConversationType(String? value) {
    return switch (value) {
      'group' => ConversationType.group,
      _ => ConversationType.direct,
    };
  }

  static ChatMessageType _parseMessageType(String? value) {
    return switch (value) {
      'image' => ChatMessageType.image,
      'voice' => ChatMessageType.voice,
      _ => ChatMessageType.text,
    };
  }

  static ChatMessageDeliveryStatus _parseMessageStatus(String? value) {
    return switch (value) {
      'sending' => ChatMessageDeliveryStatus.sending,
      'failed' => ChatMessageDeliveryStatus.failed,
      _ => ChatMessageDeliveryStatus.sent,
    };
  }

  static bool _isOnlineStatus(String? value) {
    return value == 'online';
  }

  static DateTime? _parseDateTime(Object? value) {
    final raw = value?.toString();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return DateTime.tryParse(raw);
  }

  static String _decodeTextContent(Map<String, dynamic> content) {
    for (final key in const <String>['text', 'system']) {
      final value = content[key];
      if (value is! Map<String, dynamic>) {
        continue;
      }
      final text = value['text']?.toString();
      if (text != null && text.isNotEmpty) {
        return text;
      }
    }
    return '';
  }

  static String? _decodeMediaLabel(
    Map<String, dynamic> content,
    ChatMessageType type,
  ) {
    switch (type) {
      case ChatMessageType.image:
        return '图片消息';
      case ChatMessageType.voice:
        return '语音消息';
      case ChatMessageType.text:
        return null;
    }
  }

  static int _decodeDurationMilliseconds(Map<String, dynamic> content) {
    final voice = content['voice'] is Map<String, dynamic>
        ? content['voice'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return (voice['duration_ms'] as num?)?.toInt() ?? 0;
  }

  static int _compareMessages(ChatMessage left, ChatMessage right) {
    final leftSequence = left.sequence;
    final rightSequence = right.sequence;
    if (leftSequence != null && rightSequence != null) {
      return leftSequence.compareTo(rightSequence);
    }
    return left.sentAt.compareTo(right.sentAt);
  }

  static String _avatarLabelFromJson(
    Object? value, {
    required String fallbackTitle,
  }) {
    final raw = value?.toString();
    if (raw != null && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return _avatarLabelForTitle(fallbackTitle);
  }

  static String _avatarLabelForTitle(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return '?';
    }

    final segments = trimmed
        .split(RegExp(r'\s+'))
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
    if (segments.length >= 2) {
      return (segments.first.substring(0, 1) + segments.last.substring(0, 1))
          .toUpperCase();
    }
    return trimmed.substring(0, 1).toUpperCase();
  }

  static Color _colorFromSeed(String seed) {
    const palette = <Color>[
      Color(0xFF205E72),
      Color(0xFF386641),
      Color(0xFF52796F),
      Color(0xFF5C7AEA),
      Color(0xFF8D5CF6),
      Color(0xFFE07A5F),
      Color(0xFF1D7874),
    ];
    final hash = seed.runes.fold<int>(0, (sum, rune) => sum + rune);
    return palette[hash % palette.length];
  }

  String _nextClientMessageId() {
    final micros = DateTime.now().microsecondsSinceEpoch;
    return 'client_$micros';
  }
}
