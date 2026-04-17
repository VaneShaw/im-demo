import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../common/presentation/widgets/app_avatar.dart';
import '../../domain/models/conversation_summary.dart';

class ConversationTile extends StatelessWidget {
  const ConversationTile({
    super.key,
    required this.conversation,
    required this.onTap,
  });

  final ConversationSummary conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasUnread = conversation.unreadCount > 0;

    return Material(
      color: AppColors.surfaceContainerLowest,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ConversationLeading(conversation: conversation),
              const SizedBox(width: 16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              conversation.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _formatConversationTime(conversation.lastMessageAt),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.outline,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      DefaultTextStyle(
                        style:
                            theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ) ??
                            const TextStyle(),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    if (conversation.type ==
                                            ConversationType.group &&
                                        conversation.lastMessageSenderName !=
                                            null) ...[
                                      TextSpan(
                                        text:
                                            '${conversation.lastMessageSenderName}: ',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                    TextSpan(
                                      text: conversation.lastMessagePreview,
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!hasUnread) const SizedBox(width: 18),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatConversationTime(DateTime value) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfValueDay = DateTime(value.year, value.month, value.day);
    final dayGap = startOfToday.difference(startOfValueDay).inDays;

    if (dayGap == 0) {
      final hour = value.hour.toString().padLeft(2, '0');
      final minute = value.minute.toString().padLeft(2, '0');
      final period = value.hour < 12 ? '上午' : '下午';
      return '$period$hour:$minute';
    }

    if (dayGap == 1) {
      return '昨天';
    }

    if (dayGap < 7) {
      const weekdays = <String>['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
      return weekdays[value.weekday - 1];
    }

    return '${value.month}月${value.day}日';
  }
}

class _ConversationLeading extends StatelessWidget {
  const _ConversationLeading({required this.conversation});

  final ConversationSummary conversation;

  @override
  Widget build(BuildContext context) {
    final child = conversation.type == ConversationType.group
        ? Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFB1F2BB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.groups_rounded, color: Color(0xFF2F6A3F)),
          )
        : AppAvatar(
            label: conversation.avatarLabel,
            imageUrl: conversation.avatarUrl,
            color: conversation.avatarColor,
            size: 56,
            showOnlineDot: false,
          );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (conversation.unreadCount > 0)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              width: conversation.unreadCount > 9 ? 20 : 18,
              height: conversation.unreadCount > 9 ? 20 : 18,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.surfaceContainerLowest,
                  width: 2,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                conversation.unreadCount > 99
                    ? '9+'
                    : '${conversation.unreadCount}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
