import 'package:flutter/material.dart';

import '../../../../../core/constants/app_constants.dart';

/// 第二个 Tab：用列表展示 Flutter 入门概念（配合 [MainTabPage] 里的注释一起读）。
class LearnTabContent extends StatelessWidget {
  const LearnTabContent({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final basics = <_Concept>[
      const _Concept(
        title: 'Widget',
        body:
            '界面一切皆 Widget。分为 StatelessWidget（无内部可变状态）和 '
            'StatefulWidget（配合 State 对象保存可变状态）。',
      ),
      const _Concept(
        title: 'BuildContext',
        body:
            'build(BuildContext context) 里的 context 表示当前 Widget 在树中的位置，'
            '可用来取主题 Theme.of(context)、导航 Navigator、媒体查询 MediaQuery 等。',
      ),
      const _Concept(
        title: 'MaterialApp / Scaffold',
        body:
            'MaterialApp 提供路由、主题、文字方向等应用级配置；'
            'Scaffold 是单页骨架：AppBar、body、FloatingActionButton、BottomSheet 等。',
      ),
      const _Concept(
        title: '顶部 Tab / 底部导航',
        body:
            'TabBar + TabBarView 适合标签在顶栏、左右滑切换；'
            '底部常用 NavigationBar 或 BottomNavigationBar，配合 IndexedStack 或 PageView 切换页面。',
      ),
      const _Concept(
        title: '布局常用组件',
        body:
            'Row 横向、Column 纵向、Stack 叠放、Expanded/Flexible 在 Row/Column 里分配剩余空间，'
            'ListView/GridView 处理长列表。',
      ),
    ];

    return SafeArea(
      child: ListView.separated(
        padding: const EdgeInsets.all(AppConstants.pageHorizontalPadding),
        itemCount: basics.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final item = basics[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(item.body, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Concept {
  const _Concept({required this.title, required this.body});

  final String title;
  final String body;
}
