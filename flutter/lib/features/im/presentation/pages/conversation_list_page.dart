import 'package:flutter/material.dart';

import '../../../../app/dependencies/app_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../common/presentation/widgets/app_empty_state.dart';
import '../../../common/presentation/widgets/app_top_bar.dart';
import '../../../common/presentation/widgets/search_field.dart';
import '../../application/conversation_list_controller.dart';
import '../../domain/models/conversation_summary.dart';
import '../widgets/conversation_tile.dart';
import 'chat_detail_page.dart';

class ConversationListPage extends StatefulWidget {
  const ConversationListPage({super.key});

  @override
  State<ConversationListPage> createState() => _ConversationListPageState();
}

class _ConversationListPageState extends State<ConversationListPage> {
  late final ConversationListController _controller;
  bool _didInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) {
      return;
    }

    _controller = ConversationListController(
      repository: AppScope.of(context).imRepository,
    );
    _didInit = true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final conversations = _controller.conversations;

        return ColoredBox(
          color: AppColors.surfaceContainerLow,
          child: Column(
            children: [
              AppTopBar(
                title: '耳语',
                height: 64,
                titleStyle: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                leading: IconButton(
                  onPressed: () {},
                  icon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                  ),
                ),
                actions: [
                  IconButton(
                    onPressed: () => _showPlaceholder('发起会话入口将在下一阶段补齐。'),
                    icon: const Icon(
                      Icons.add_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: SearchField(
                  hintText: '搜索',
                  fillColor: AppColors.surfaceContainerLowest,
                  onChanged: _controller.updateSearchQuery,
                ),
              ),
              Expanded(
                child: _controller.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : conversations.isEmpty
                    ? _EmptyState(query: _controller.searchQuery)
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 96),
                        itemCount: conversations.length,
                        separatorBuilder: (context, index) => const Divider(
                          height: 1,
                          thickness: 1,
                          indent: 86,
                          endIndent: 16,
                          color: AppColors.surfaceContainerLow,
                        ),
                        itemBuilder: (context, index) {
                          final conversation = conversations[index];
                          return ConversationTile(
                            key: ValueKey<String>(conversation.id),
                            conversation: conversation,
                            onTap: () =>
                                _openConversation(context, conversation),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openConversation(
    BuildContext context,
    ConversationSummary conversation,
  ) {
    Navigator.of(context).pushNamed(
      AppRouter.chatDetail,
      arguments: ChatDetailPageArgs(conversationId: conversation.id),
    );
  }

  void _showPlaceholder(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final message = query.isEmpty ? '当前没有会话' : '没有匹配 "$query" 的结果';

    return AppEmptyState(
      title: '会话列表为空',
      message: message,
      icon: Icons.mark_chat_read_outlined,
    );
  }
}
