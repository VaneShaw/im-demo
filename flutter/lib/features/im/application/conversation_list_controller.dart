import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/models/conversation_summary.dart';
import '../domain/repositories/im_repository.dart';

class ConversationListController extends ChangeNotifier {
  ConversationListController({required ImRepository repository})
    : _repository = repository {
    _subscription = _repository.watchConversationSummaries().listen((items) {
      _allConversations = items;
      _isLoading = false;
      notifyListeners();
    });
  }

  final ImRepository _repository;
  late final StreamSubscription<List<ConversationSummary>> _subscription;

  bool _isLoading = true;
  String _searchQuery = '';
  Timer? _searchDebounce;
  List<ConversationSummary> _allConversations = const <ConversationSummary>[];

  bool get isLoading => _isLoading;

  String get searchQuery => _searchQuery;

  int get totalCount => _allConversations.length;

  int get unreadConversationCount =>
      _allConversations.where((item) => item.unreadCount > 0).length;

  int get totalUnreadCount =>
      _allConversations.fold<int>(0, (sum, item) => sum + item.unreadCount);

  int get groupConversationCount => _allConversations
      .where((item) => item.type == ConversationType.group)
      .length;

  List<ConversationSummary> get conversations {
    if (_searchQuery.isEmpty) {
      return _allConversations;
    }

    final query = _searchQuery.toLowerCase();
    return _allConversations.where((conversation) {
      final title = conversation.title.toLowerCase();
      final preview = conversation.listSubtitle.toLowerCase();
      final sender = conversation.lastMessageSenderName?.toLowerCase() ?? '';
      final typingUser = conversation.typingUserName?.toLowerCase() ?? '';
      return title.contains(query) ||
          preview.contains(query) ||
          sender.contains(query) ||
          typingUser.contains(query);
    }).toList();
  }

  void updateSearchQuery(String value) {
    final nextValue = value.trim();
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (nextValue == _searchQuery) {
        return;
      }

      _searchQuery = nextValue;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _subscription.cancel();
    super.dispose();
  }
}
