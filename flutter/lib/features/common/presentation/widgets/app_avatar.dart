import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.label,
    this.imageUrl,
    this.color,
    this.size = 48,
    this.showOnlineDot = false,
    this.isCircular = false,
  });

  final String label;
  final String? imageUrl;
  final Color? color;
  final double size;
  final bool showOnlineDot;
  final bool isCircular;

  @override
  Widget build(BuildContext context) {
    final avatarColor = color ?? _colorFromLabel(label);
    final borderRadius = BorderRadius.circular(isCircular ? size / 2 : 12);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: borderRadius,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    avatarColor.withValues(alpha: 0.88),
                    avatarColor.withValues(alpha: 0.54),
                  ],
                ),
              ),
              child: imageUrl != null
                  ? Image.network(
                      imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _FallbackLabel(label: label, size: size),
                    )
                  : _FallbackLabel(label: label, size: size),
            ),
          ),
          if (showOnlineDot)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _colorFromLabel(String value) {
    const palette = <Color>[
      Color(0xFF205E72),
      Color(0xFF386641),
      Color(0xFF52796F),
      Color(0xFF5C7AEA),
      Color(0xFF8D5CF6),
      Color(0xFFE07A5F),
      Color(0xFF1D7874),
    ];

    final hash = value.runes.fold<int>(0, (sum, rune) => sum + rune);
    return palette[hash % palette.length];
  }
}

class _FallbackLabel extends StatelessWidget {
  const _FallbackLabel({required this.label, required this.size});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}
