import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../app/dependencies/app_scope.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/app_api_client.dart';
import '../../../common/presentation/widgets/app_empty_state.dart';
import '../../../common/presentation/widgets/app_top_bar.dart';
import '../../../common/presentation/widgets/status_chip.dart';
import '../../application/chat_session_controller.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/conversation_summary.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/message_bubble.dart';

class ChatDetailPageArgs {
  const ChatDetailPageArgs({required this.conversationId});

  final String conversationId;
}

class ChatDetailPage extends StatefulWidget {
  const ChatDetailPage({super.key, required this.conversationId});

  final String conversationId;

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  late final ChatSessionController _controller;
  late final TextEditingController _inputController;
  late final ScrollController _scrollController;
  bool _didInit = false;
  bool _textOnlyMode = false;
  String? _debugAutoSendText;
  bool _didAutoSendDebugText = false;

  bool _canSend = false;
  int _lastMessageCount = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) {
      return;
    }

    final dependencies = AppScope.of(context);
    _textOnlyMode = dependencies.runtimeConfig.useRemoteBackend;
    if (dependencies.runtimeConfig.debugOpenConversationId ==
        widget.conversationId) {
      _debugAutoSendText = dependencies.runtimeConfig.debugAutoSendText;
    }
    _controller = ChatSessionController(
      conversationId: widget.conversationId,
      repository: dependencies.imRepository,
      imagePickerService: dependencies.imagePickerService,
      voiceRecorderService: dependencies.voiceRecorderService,
      voicePlaybackService: dependencies.voicePlaybackService,
    );
    _controller.addListener(_handleSessionChanged);
    _didInit = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeAutoSendDebugText();
    });
  }

  @override
  void initState() {
    super.initState();
    _inputController = TextEditingController();
    _inputController.addListener(_handleInputChanged);
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _controller.removeListener(_handleSessionChanged);
    _controller.dispose();
    _inputController
      ..removeListener(_handleInputChanged)
      ..dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final conversation = _controller.conversation;

        return Scaffold(
          backgroundColor: AppColors.surfaceContainerLow,
          body: Column(
            children: [
              AppTopBar(
                title: conversation?.title ?? '聊天',
                subtitle: _buildSubtitle(conversation),
                alignment: AppTopBarAlignment.start,
                height: 64,
                titleStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
                subtitleStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color:
                      conversation != null &&
                          (conversation.isOnline || conversation.isTyping)
                      ? AppColors.primary
                      : AppColors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
                leading: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded),
                ),
                actions: [
                  IconButton(
                    tooltip: '更多',
                    onPressed: conversation == null
                        ? null
                        : () => _controller.toggleReadReceipts(
                            !conversation.showReadReceipts,
                          ),
                    icon: const Icon(Icons.more_horiz_rounded),
                  ),
                ],
              ),
              Expanded(child: _buildBody(context, conversation)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ConversationSummary? conversation) {
    if (_controller.isLoading && conversation == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (conversation == null) {
      return const AppEmptyState(
        title: '会话不存在',
        message: '当前会话可能已被移除。',
        icon: Icons.chat_bubble_outline_rounded,
      );
    }

    return Column(
      children: [
        Expanded(
          child: ColoredBox(
            color: AppColors.surfaceContainerLow,
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(
                AppConstants.pageHorizontalPadding,
                18,
                AppConstants.pageHorizontalPadding,
                18,
              ),
              itemCount: _controller.messages.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: StatusChip(
                        label: _formatTimelineDate(
                          _controller.messages.isEmpty
                              ? null
                              : _controller.messages.first.sentAt,
                        ),
                      ),
                    ),
                  );
                }

                if (index == 1) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: StatusChip(
                        label: conversation.isEncrypted ? '端到端加密' : '阅读模式',
                        icon: conversation.isEncrypted
                            ? Icons.lock_outline_rounded
                            : Icons.chrome_reader_mode_outlined,
                      ),
                    ),
                  );
                }

                final message = _controller.messages[index - 2];
                final isCurrentUser =
                    message.senderId == _controller.currentUser.id;
                final sender = _controller.userFor(message.senderId);
                return MessageBubble(
                  key: ValueKey<String>(message.id),
                  message: message,
                  sender: sender,
                  isCurrentUser: isCurrentUser,
                  showReadReceipts: conversation.showReadReceipts,
                  showSenderName:
                      !isCurrentUser &&
                      conversation.type == ConversationType.group,
                  isPlayingVoice: _controller.isPlayingVoiceMessage(message.id),
                  voicePosition: _controller.playbackPositionFor(message.id),
                  voiceDuration: _controller.playbackDurationFor(message),
                  onRetryTap:
                      isCurrentUser &&
                          message.type == ChatMessageType.text &&
                          message.status == ChatMessageDeliveryStatus.failed
                      ? () => unawaited(_handleRetryTextMessage(message))
                      : null,
                  onVoiceTap:
                      message.type == ChatMessageType.voice &&
                          message.mediaPath != null &&
                          message.mediaPath!.isNotEmpty
                      ? () => _runWithNotice(
                          () => _controller.toggleVoicePlayback(message),
                        )
                      : null,
                );
              },
            ),
          ),
        ),
        ChatInputBar(
          controller: _inputController,
          textOnlyMode: _textOnlyMode,
          canSend: _canSend,
          isRecording: _controller.isRecordingVoice,
          recordingDuration: _controller.recordingDuration,
          onSendText: _handleSendText,
          onSendImage: _handleSendImage,
          onSendVoice: _handleSendVoice,
        ),
      ],
    );
  }

  String? _buildSubtitle(ConversationSummary? conversation) {
    if (conversation == null) {
      return null;
    }

    if (conversation.isTyping) {
      if (conversation.type == ConversationType.group) {
        return '${conversation.typingUserName ?? '有人'}正在输入...';
      }
      return '正在输入...';
    }

    if (conversation.isOnline) {
      return '在线';
    }

    if (conversation.type == ConversationType.group) {
      return '${conversation.memberCount} 位成员';
    }

    return '离线';
  }

  void _handleInputChanged() {
    final nextCanSend = _inputController.text.trim().isNotEmpty;
    if (nextCanSend == _canSend) {
      return;
    }

    setState(() {
      _canSend = nextCanSend;
    });
  }

  Future<void> _handleSendText() async {
    final text = _inputController.text;
    if (text.trim().isEmpty) {
      return;
    }

    _inputController.clear();
    try {
      await _controller.sendText(text);
    } catch (error) {
      _showNotice(_formatSendError(error));
    }
  }

  Future<void> _handleRetryTextMessage(ChatMessage message) async {
    try {
      await _controller.retryFailedTextMessage(message);
    } catch (error) {
      _showNotice(_formatSendError(error));
    }
  }

  Future<void> _handleSendImage() {
    return _runWithNotice(_controller.pickAndSendImage);
  }

  Future<void> _handleSendVoice() {
    return _runWithNotice(_controller.toggleVoiceRecording);
  }

  void _handleSessionChanged() {
    _maybeAutoSendDebugText();

    final nextCount = _controller.messages.length;
    if (nextCount == _lastMessageCount) {
      return;
    }

    _lastMessageCount = nextCount;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }

      final position = _scrollController.position.maxScrollExtent;
      _scrollController.animateTo(
        position,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _runWithNotice(Future<String?> Function() action) async {
    final message = await action();
    if (!mounted || message == null) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showNotice(String message) {
    if (!mounted || message.trim().isEmpty) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatSendError(Object error) {
    if (error is SocketException) {
      return '发送失败，当前网络不可用。';
    }
    if (error is AppApiException) {
      final message = error.message.trim();
      if (message.isNotEmpty) {
        return '发送失败：$message';
      }
    }
    return '发送失败，请稍后重试。';
  }

  void _maybeAutoSendDebugText() {
    final text = _debugAutoSendText;
    if (_didAutoSendDebugText || text == null || text.isEmpty) {
      return;
    }
    if (_controller.isLoading) {
      return;
    }

    _didAutoSendDebugText = true;
    _inputController.text = text;
    unawaited(_handleSendText());
  }

  String _formatTimelineDate(DateTime? value) {
    if (value == null) {
      return '今天';
    }

    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfValueDay = DateTime(value.year, value.month, value.day);
    final dayGap = startOfToday.difference(startOfValueDay).inDays;

    if (dayGap == 0) {
      return '今天';
    }
    if (dayGap == 1) {
      return '昨天';
    }
    return '${value.month}月${value.day}日';
  }
}
