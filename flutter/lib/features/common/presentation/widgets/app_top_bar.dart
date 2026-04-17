import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

enum AppTopBarAlignment { center, start }

class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const <Widget>[],
    this.height = 56,
    this.alignment = AppTopBarAlignment.center,
    this.titleStyle,
    this.subtitleStyle,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final double height;
  final AppTopBarAlignment alignment;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safeTop = MediaQuery.paddingOf(context).top;
    final resolvedTitleStyle =
        titleStyle ??
        theme.textTheme.titleLarge?.copyWith(color: AppColors.onSurface);
    final resolvedSubtitleStyle =
        subtitleStyle ??
        theme.textTheme.labelMedium?.copyWith(
          color: AppColors.success,
          fontWeight: FontWeight.w600,
        );

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: safeTop + height,
          padding: EdgeInsets.only(top: safeTop, left: 6, right: 6),
          color: AppColors.surface.withValues(alpha: 0.85),
          child: alignment == AppTopBarAlignment.center
              ? Stack(
                  children: [
                    Align(
                      alignment: Alignment.center,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 80),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: resolvedTitleStyle,
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: resolvedSubtitleStyle,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(width: 56, child: leading),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: actions,
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    SizedBox(width: 44, child: leading),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: resolvedTitleStyle,
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: resolvedSubtitleStyle,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Row(mainAxisSize: MainAxisSize.min, children: actions),
                  ],
                ),
        ),
      ),
    );
  }
}
