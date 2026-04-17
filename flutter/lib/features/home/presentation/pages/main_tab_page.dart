import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../contacts/presentation/pages/contacts_page.dart';
import '../../../discover/presentation/pages/discover_page.dart';
import '../../../im/presentation/pages/conversation_list_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';

// =============================================================================
// 底部主导航（结合本文件阅读）
// -----------------------------------------------------------------------------
// 1) [StatefulWidget]：当前选中的 Tab 下标会变，用 setState 触发界面更新。
// 2) [IndexedStack]：只显示 index 对应的那一页，但子页面会保持在树里（不销毁），
//    切换回来时滚动位置等状态还在；若不需要保留状态可改用直接 children[_index]。
// 3) [NavigationBar]：Material 3 的底部导航（替代旧的 BottomNavigationBar 视觉）。
// 4) 顶部 [AppBar] 与底部导航是两块区域：标题在顶，切换入口在底，符合常见 App 习惯。
// =============================================================================

/// 应用主界面：底部 [NavigationBar] + 多页内容。
///
/// 路由入口见 [AppRouter]。
class MainTabPage extends StatefulWidget {
  const MainTabPage({super.key});

  @override
  State<MainTabPage> createState() => _MainTabPageState();
}

class _MainTabPageState extends State<MainTabPage> {
  int _index = 0;

  static const List<_TabItem> _tabs = [
    _TabItem(
      label: '聊天',
      icon: Icons.chat_bubble_outline_rounded,
      selectedIcon: Icons.chat_bubble_rounded,
      page: ConversationListPage(),
    ),
    _TabItem(
      label: '通讯录',
      icon: Icons.group_outlined,
      selectedIcon: Icons.group,
      page: ContactsPage(),
    ),
    _TabItem(
      label: '发现',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore,
      page: DiscoverPage(),
    ),
    _TabItem(
      label: '我',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      page: ProfilePage(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _tabs.map((item) => item.page).toList(),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 80,
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
          child: Row(
            children: List<Widget>.generate(_tabs.length, (index) {
              final item = _tabs[index];
              final selected = index == _index;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => setState(() => _index = index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.surfaceContainerHighest.withValues(
                                alpha: 0.3,
                              )
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            selected ? item.selectedIcon : item.icon,
                            size: 23,
                            color: selected
                                ? AppColors.primaryContainer
                                : AppColors.onSurfaceVariant,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  fontSize: 10,
                                  color: selected
                                      ? AppColors.primaryContainer
                                      : AppColors.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _TabItem {
  const _TabItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.page,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;
}
