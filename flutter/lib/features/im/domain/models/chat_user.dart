import 'package:flutter/material.dart';

class ChatUser {
  const ChatUser({
    required this.id,
    required this.name,
    required this.avatarLabel,
    required this.avatarColor,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String avatarLabel;
  final Color avatarColor;
  final String? avatarUrl;
}
