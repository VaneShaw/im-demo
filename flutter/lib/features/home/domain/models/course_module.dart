import 'package:flutter/material.dart';

/// 课程模块卡片对应的数据（类似 UITableView 里 cell 绑定的 model）。
///
/// 网络/本地 JSON 可先解析成 Map，再 `CourseModule.fromJson` 转成该类型。
class CourseModule {
  const CourseModule({
    required this.id,
    required this.title,
    required this.description,
    required this.progressPercent,
    required this.tags,
    required this.tint,
    required this.accent,
    required this.illustration,
  });

  /// 业务主键，用于列表 key、跳转详情等。
  final String id;
  final String title;
  final String description;

  /// 0–100，用于进度条。
  final int progressPercent;
  final List<String> tags;

  final Color tint;
  final Color accent;
  final IconData illustration;

  /// 示例：后续接接口时可按需实现。
  // factory CourseModule.fromJson(Map<String, dynamic> json) { ... }
}
