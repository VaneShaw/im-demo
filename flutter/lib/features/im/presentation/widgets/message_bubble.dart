import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../common/presentation/widgets/app_avatar.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/chat_user.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.sender,
    required this.isCurrentUser,
    required this.showReadReceipts,
    required this.showSenderName,
    required this.isPlayingVoice,
    required this.voicePosition,
    required this.voiceDuration,
    this.onVoiceTap,
    this.onRetryTap,
  });

  final ChatMessage message;
  final ChatUser? sender;
  final bool isCurrentUser;
  final bool showReadReceipts;
  final bool showSenderName;
  final bool isPlayingVoice;
  final Duration voicePosition;
  final Duration voiceDuration;
  final VoidCallback? onVoiceTap;
  final VoidCallback? onRetryTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bubbleColor = isCurrentUser
        ? AppColors.primaryContainer
        : AppColors.surfaceContainerHighest;
    final tapHandler = message.status == ChatMessageDeliveryStatus.failed
        ? onRetryTap
        : message.type == ChatMessageType.voice
        ? onVoiceTap
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isCurrentUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isCurrentUser) ...[
            _Avatar(sender: sender),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isCurrentUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (showSenderName && sender != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 4),
                    child: Text(
                      sender!.name,
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                GestureDetector(
                  onTap: tapHandler,
                  behavior: HitTestBehavior.opaque,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(12),
                          topRight: const Radius.circular(12),
                          bottomLeft: Radius.circular(isCurrentUser ? 12 : 2),
                          bottomRight: Radius.circular(isCurrentUser ? 2 : 12),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: _MessageContent(
                          message: message,
                          contentColor: AppColors.onSurface,
                          accentColor: isCurrentUser
                              ? AppColors.primary
                              : AppColors.onSurface,
                          isPlayingVoice: isPlayingVoice,
                          voicePosition: voicePosition,
                          voiceDuration: voiceDuration,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(_buildMetaLabel(), style: theme.textTheme.labelSmall),
              ],
            ),
          ),
          if (isCurrentUser) ...[
            const SizedBox(width: 8),
            _Avatar(sender: sender),
          ],
        ],
      ),
    );
  }

  String _buildMetaLabel() {
    final timeLabel = _formatMessageTime(message.sentAt);
    final statusLabel = switch (message.status) {
      ChatMessageDeliveryStatus.sending => '发送中',
      ChatMessageDeliveryStatus.failed =>
        onRetryTap == null ? '发送失败' : '发送失败，点击重试',
      ChatMessageDeliveryStatus.sent => null,
    };
    final readReceiptLabel = isCurrentUser && showReadReceipts
        ? _buildReadReceiptLabel(message)
        : null;

    return <String>[
      timeLabel,
      if (statusLabel != null) statusLabel,
      if (readReceiptLabel != null) readReceiptLabel,
    ].join(' · ');
  }

  String? _buildReadReceiptLabel(ChatMessage value) {
    if (value.status != ChatMessageDeliveryStatus.sent) {
      return null;
    }

    if (value.recipientCount <= 1) {
      return value.readCount > 0 ? '已读' : '未读';
    }

    return '${value.readCount}/${value.recipientCount} 已读';
  }

  String _formatMessageTime(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour < 12 ? '上午' : '下午';
    return '$period $hour:$minute';
  }
}

class _MessageContent extends StatelessWidget {
  const _MessageContent({
    required this.message,
    required this.contentColor,
    required this.accentColor,
    required this.isPlayingVoice,
    required this.voicePosition,
    required this.voiceDuration,
  });

  final ChatMessage message;
  final Color contentColor;
  final Color accentColor;
  final bool isPlayingVoice;
  final Duration voicePosition;
  final Duration voiceDuration;

  @override
  Widget build(BuildContext context) {
    switch (message.type) {
      case ChatMessageType.text:
        return Text(
          message.text ?? '',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: contentColor, height: 1.42),
        );
      case ChatMessageType.image:
        final mediaBytes = message.mediaBytes;
        final mediaPath = message.mediaPath;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: mediaBytes != null
                  ? Image.memory(
                      mediaBytes,
                      width: 180,
                      height: 118,
                      fit: BoxFit.cover,
                    )
                  : mediaPath != null && mediaPath.isNotEmpty
                  ? Image.file(
                      File(mediaPath),
                      width: 180,
                      height: 118,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _ImagePlaceholder(accentColor: accentColor),
                    )
                  : _ImagePlaceholder(accentColor: accentColor),
            ),
            const SizedBox(height: 8),
            Text(
              message.mediaLabel ?? '图片消息',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: contentColor.withValues(alpha: 0.78),
              ),
            ),
          ],
        );
      case ChatMessageType.voice:
        final effectiveDuration = voiceDuration == Duration.zero
            ? message.voiceDuration
            : voiceDuration;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isPlayingVoice
                  ? Icons.graphic_eq_rounded
                  : Icons.play_arrow_rounded,
              color: accentColor,
            ),
            const SizedBox(width: 10),
            Container(
              width: 72,
              height: 4,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
              ),
              child: FractionallySizedBox(
                widthFactor: effectiveDuration == Duration.zero
                    ? 0
                    : (voicePosition.inMilliseconds /
                              effectiveDuration.inMilliseconds)
                          .clamp(0.0, 1.0)
                          .toDouble(),
                alignment: Alignment.centerLeft,
                child: Container(
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              _formatDuration(effectiveDuration),
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: contentColor),
            ),
          ],
        );
    }
  }

  String _formatDuration(Duration value) {
    final safeValue = value <= Duration.zero
        ? const Duration(seconds: 1)
        : value;
    final minutes = safeValue.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final seconds = safeValue.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({required this.accentColor});

  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      height: 118,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withValues(alpha: 0.84),
            accentColor.withValues(alpha: 0.4),
          ],
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.photo_library_outlined,
          color: Colors.white,
          size: 34,
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.sender});

  final ChatUser? sender;

  @override
  Widget build(BuildContext context) {
    final user = sender;
    if (user == null) {
      return const AppAvatar(label: '?', size: 36);
    }

    return AppAvatar(
      label: user.avatarLabel,
      imageUrl: user.avatarUrl,
      color: user.avatarColor,
      size: 36,
    );
  }
}
