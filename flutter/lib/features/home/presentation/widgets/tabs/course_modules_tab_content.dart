import 'package:flutter/material.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../domain/models/course_module.dart';
import '../../pages/course_module_detail_page.dart';
import '../course_module_card.dart';

/// 课程模块列表 Tab：只负责 [ListView] + 数据源；单行 UI 见 [CourseModuleCard]。
class CourseModulesTabContent extends StatelessWidget {
  const CourseModulesTabContent({super.key});

  /// 示例数据；后续可换成 ViewModel / Repository 异步拉取。
  static const List<CourseModule> _modules = [
    CourseModule(
      id: 'pinyin',
      title: '拼音启蒙',
      description: '从声母韵母开始，打好发音基础。',
      progressPercent: 7,
      tags: ['5大核心模块', '循序渐进学习'],
      tint: Color(0xFFE3F2FD),
      accent: Color(0xFF2196F3),
      illustration: Icons.menu_book_rounded,
    ),
    CourseModule(
      id: 'hanzi',
      title: '走进汉字',
      description: '常用高频字词，感受汉字文化。',
      progressPercent: 6,
      tags: ['常用高频掌握', '解码千年文化'],
      tint: Color(0xFFE8F5E9),
      accent: Color(0xFF43A047),
      illustration: Icons.brush_rounded,
    ),
    CourseModule(
      id: 'myth',
      title: '神话传说',
      description: '经典故事与成语典故，轻松拓展阅读。',
      progressPercent: 3,
      tags: ['故事导读', '文化拓展'],
      tint: Color(0xFFFFF8E1),
      accent: Color(0xFFFFA000),
      illustration: Icons.auto_stories_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.pageHorizontalPadding,
          12,
          AppConstants.pageHorizontalPadding,
          24,
        ),
        itemCount: _modules.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final module = _modules[index];
          return CourseModuleCard(
            key: ValueKey<String>(module.id),
            module: module,
            onTap: () => _openCourseDetail(context, module),
            onOpenDetail: () => _openCourseDetail(context, module),
          );
        },
      ),
    );
  }

  static void _openCourseDetail(BuildContext context, CourseModule module) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CourseModuleDetailPage(module: module),
      ),
    );
  }
}
