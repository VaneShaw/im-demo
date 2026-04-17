import 'package:flutter/material.dart';

enum ConversationType { direct, group }

class ConversationSummary {
  const ConversationSummary({
    required this.id,
    required this.title,
    required this.type,
    required this.avatarLabel,
    required this.avatarColor,
    this.avatarUrl,
    required this.lastMessagePreview,
    required this.lastMessageAt,
    required this.unreadCount,
    required this.isPinned,
    required this.isMuted,
    required this.isOnline,
    required this.isEncrypted,
    required this.showReadReceipts,
    required this.memberCount,
    this.isTyping = false,
    this.typingUserName,
    this.lastMessageSenderName,
    this.draftText,
  });

  final String id;
  final String title;
  final ConversationType type;
  final String avatarLabel;
  final Color avatarColor;
  final String? avatarUrl;
  final String lastMessagePreview;
  final String? lastMessageSenderName;
  final DateTime lastMessageAt;
  final int unreadCount;
  final bool isPinned;
  final bool isMuted;
  final bool isOnline;
  final bool isEncrypted;
  final bool showReadReceipts;
  final int memberCount;
  final bool isTyping;
  final String? typingUserName;
  final String? draftText;

  String get listSubtitle {
    if (isTyping) {
      if (type == ConversationType.group) {
        final userName = typingUserName;
        return userName == null || userName.isEmpty
            ? '有人正在输入...'
            : '$userName 正在输入...';
      }

      return '正在输入...';
    }

    final draft = draftText;
    if (draft != null && draft.trim().isNotEmpty) {
      return '[草稿] $draft';
    }

    final senderName = lastMessageSenderName;
    if (senderName == null || senderName.isEmpty) {
      return lastMessagePreview;
    }

    return '$senderName: $lastMessagePreview';
  }

  ConversationSummary copyWith({
    String? title,
    String? avatarLabel,
    Color? avatarColor,
    Object? avatarUrl = _sentinel,
    String? lastMessagePreview,
    DateTime? lastMessageAt,
    int? unreadCount,
    bool? isPinned,
    bool? isMuted,
    bool? isOnline,
    bool? isEncrypted,
    bool? showReadReceipts,
    int? memberCount,
    bool? isTyping,
    Object? typingUserName = _sentinel,
    Object? lastMessageSenderName = _sentinel,
    Object? draftText = _sentinel,
  }) {
    return ConversationSummary(
      id: id,
      title: title ?? this.title,
      type: type,
      avatarLabel: avatarLabel ?? this.avatarLabel,
      avatarColor: avatarColor ?? this.avatarColor,
      avatarUrl: identical(avatarUrl, _sentinel)
          ? this.avatarUrl
          : avatarUrl as String?,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastMessageSenderName: identical(lastMessageSenderName, _sentinel)
          ? this.lastMessageSenderName
          : lastMessageSenderName as String?,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      isPinned: isPinned ?? this.isPinned,
      isMuted: isMuted ?? this.isMuted,
      isOnline: isOnline ?? this.isOnline,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      showReadReceipts: showReadReceipts ?? this.showReadReceipts,
      memberCount: memberCount ?? this.memberCount,
      isTyping: isTyping ?? this.isTyping,
      typingUserName: identical(typingUserName, _sentinel)
          ? this.typingUserName
          : typingUserName as String?,
      draftText: identical(draftText, _sentinel)
          ? this.draftText
          : draftText as String?,
    );
  }

  static const Object _sentinel = Object();
}
