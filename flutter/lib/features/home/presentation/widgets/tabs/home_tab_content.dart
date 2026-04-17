import 'package:flutter/material.dart';

import '../../../../../core/constants/app_constants.dart';
import '../feature_card.dart';

/// 第一个 Tab 的内容：保留原来的「框架说明」，作为可滚动的单列布局示例。
class HomeTabContent extends StatelessWidget {
  const HomeTabContent({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <_FrameworkSection>[
      const _FrameworkSection(
        title: 'App Layer',
        description: '统一管理入口、路由、主题和应用级配置。',
      ),
      const _FrameworkSection(
        title: 'Core Layer',
        description: '沉淀常量、工具类、基础组件与通用能力。',
      ),
      const _FrameworkSection(
        title: 'Feature Layer',
        description: '按业务模块拆分页面、状态、数据与交互逻辑。',
      ),
    ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppConstants.pageHorizontalPadding),
        children: [
          Text(
            'Flutter 项目框架',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          Text(
            '这个骨架已经把应用入口、分层结构和示例 feature 放好了，适合继续接业务代码。',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppConstants.sectionSpacing),
          for (final item in items) ...[
            FeatureCard(title: item.title, description: item.description),
            const SizedBox(height: AppConstants.cardSpacing),
          ],
        ],
      ),
    );
  }
}

class _FrameworkSection {
  const _FrameworkSection({required this.title, required this.description});

  final String title;
  final String description;
}
