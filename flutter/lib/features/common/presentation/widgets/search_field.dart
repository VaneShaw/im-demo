import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    this.hintText = '搜索',
    this.controller,
    this.onChanged,
    this.fillColor = AppColors.surfaceContainerLowest,
    this.contentPadding,
  });

  final String hintText;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final Color fillColor;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: fillColor,
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.outline),
        contentPadding:
            contentPadding ??
            const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    );
  }
}
