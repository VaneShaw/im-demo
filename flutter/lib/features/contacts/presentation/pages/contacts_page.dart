import 'package:flutter/material.dart';

import '../../../../app/dependencies/app_scope.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/app_icon_mapper.dart';
import '../../../common/presentation/widgets/app_avatar.dart';
import '../../../common/presentation/widgets/app_empty_state.dart';
import '../../../common/presentation/widgets/app_top_bar.dart';
import '../../../common/presentation/widgets/search_field.dart';
import '../../domain/models/contact_models.dart';

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late Future<ContactsPayload> _future;
  final Map<String, GlobalKey> _sectionKeys = <String, GlobalKey>{};
  bool _didInit = false;
  String _query = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) {
      return;
    }

    _future = AppScope.of(context).contactsRepository.load();
    _didInit = true;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ContactsPayload>(
      future: _future,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final groups = data == null
            ? const <ContactGroup>[]
            : _filteredGroups(data);

        return ColoredBox(
          color: AppColors.surfaceContainerLow,
          child: Stack(
            children: [
              Column(
                children: [
                  AppTopBar(
                    title: '耳语',
                    height: 64,
                    titleStyle: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontSize: 18, fontWeight: FontWeight.w600),
                    leading: IconButton(
                      onPressed: () => _showPlaceholder('联系人搜索会在下一阶段接真实接口。'),
                      icon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    actions: [
                      IconButton(
                        onPressed: () => _showPlaceholder('新增联系人流程留到 P1。'),
                        icon: const Icon(
                          Icons.add_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  Expanded(child: _buildBody(snapshot, groups)),
                ],
              ),
              if (data != null && _query.isEmpty)
                Positioned(
                  top: 180,
                  right: 4,
                  bottom: 96,
                  child: _AlphabetIndexBar(
                    indexes: data.indexList,
                    onTap: _scrollToSection,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(
    AsyncSnapshot<ContactsPayload> snapshot,
    List<ContactGroup> groups,
  ) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }

    if (snapshot.hasError) {
      return const AppEmptyState(
        title: '通讯录暂时不可用',
        message: '联系人接口加载失败，请稍后重试。',
        icon: Icons.error_outline_rounded,
      );
    }

    final data = snapshot.data;
    if (data == null) {
      return const SizedBox.shrink();
    }

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 104),
      children: [
        SearchField(
          controller: _searchController,
          hintText: '搜索联系人',
          fillColor: AppColors.surfaceContainerLowest,
          onChanged: (value) => setState(() => _query = value.trim()),
        ),
        const SizedBox(height: 20),
        if (_query.isEmpty) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: data.quickActions
                  .map(
                    (item) => _QuickActionTile(
                      item: item,
                      onTap: () => _showPlaceholder('${item.title} 入口先保留占位。'),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 28),
        ],
        if (groups.isEmpty)
          const AppEmptyState(
            title: '没有找到联系人',
            message: '试试搜索名字或首字母。',
            icon: Icons.person_search_rounded,
          )
        else
          ...groups.map(_buildGroupSection),
      ],
    );
  }

  Widget _buildGroupSection(ContactGroup group) {
    final key = _sectionKeys.putIfAbsent(group.initial, GlobalKey.new);

    return Padding(
      key: key,
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 14),
            child: Text(
              group.initial,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: group.contacts
                  .map(
                    (contact) => _ContactTile(
                      contact: contact,
                      onTap: () =>
                          _showPlaceholder('${contact.displayName} 详情页留到 P1。'),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  List<ContactGroup> _filteredGroups(ContactsPayload data) {
    if (_query.isEmpty) {
      return data.groups;
    }

    final query = _query.toLowerCase();
    return data.groups
        .map(
          (group) => ContactGroup(
            initial: group.initial,
            contacts: group.contacts.where((contact) {
              return contact.displayName.toLowerCase().contains(query) ||
                  contact.avatarText.toLowerCase().contains(query);
            }).toList(),
          ),
        )
        .where((group) => group.contacts.isNotEmpty)
        .toList();
  }

  void _scrollToSection(String initial) {
    final key = _sectionKeys[initial];
    final context = key?.currentContext;
    if (context == null) {
      return;
    }

    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: 0.02,
    );
  }

  void _showPlaceholder(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.item, required this.onTap});

  final ContactQuickAction item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconColor = switch (item.key) {
      'new_friends' => const Color(0xFFE07A3F),
      'groups' => AppColors.primary,
      'tags' => const Color(0xFF4C8BF5),
      _ => const Color(0xFF8D5CF6),
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  AppIconMapper.resolve(item.iconKey),
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  item.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({required this.contact, required this.onTap});

  final ContactItem contact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              AppAvatar(
                label: contact.avatarText,
                imageUrl: contact.avatarUrl,
                size: 48,
                isCircular: true,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  contact.displayName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlphabetIndexBar extends StatelessWidget {
  const _AlphabetIndexBar({required this.indexes, required this.onTap});

  final List<String> indexes;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: indexes
          .map(
            (item) => InkWell(
              onTap: () => onTap(item),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                child: Text(
                  item,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: item == 'A'
                        ? AppColors.primary
                        : AppColors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
