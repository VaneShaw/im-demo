import 'package:flutter/material.dart';

import '../../../../app/dependencies/app_scope.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/app_icon_mapper.dart';
import '../../../../core/utils/hex_color.dart';
import '../../../common/presentation/widgets/app_avatar.dart';
import '../../../common/presentation/widgets/app_empty_state.dart';
import '../../../common/presentation/widgets/app_top_bar.dart';
import '../../domain/models/profile_models.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<ProfilePayload> _future;
  bool _didInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) {
      return;
    }

    _future = AppScope.of(context).profileRepository.load();
    _didInit = true;
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceContainerLow,
      child: Column(
        children: [
          AppTopBar(
            title: 'Me',
            height: 56,
            titleStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
            actions: [
              IconButton(
                onPressed: () => _showPlaceholder('拍照入口先保留占位。'),
                icon: const Icon(Icons.photo_camera_outlined),
              ),
            ],
          ),
          Expanded(
            child: FutureBuilder<ProfilePayload>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError || snapshot.data == null) {
                  return const AppEmptyState(
                    title: '我的页面加载失败',
                    message: '个人中心接口暂时不可用，请稍后重试。',
                    icon: Icons.person_off_rounded,
                  );
                }

                final data = snapshot.data!;
                return ListView(
                  padding: const EdgeInsets.only(top: 4, bottom: 84),
                  children: [
                    _ProfileHeader(
                      profile: data.profile,
                      onTap: () => _showPlaceholder('个人信息页留到 P1。'),
                    ),
                    const SizedBox(height: 8),
                    ...data.groups.map(
                      (group) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _MenuSection(
                          items: group.items
                              .where((item) => item.visible)
                              .toList(),
                          onTap: (item) => _showPlaceholder(
                            '${item.title} 路由 ${item.targetValue} 暂未接入。',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  data.clientStatus.encryptedLabel,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.6,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                ),
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: AppColors.outline.withValues(
                                      alpha: 0.4,
                                    ),
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                child: Text(
                                  data.clientStatus.currentVersion,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: AppColors.outline),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showPlaceholder(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile, required this.onTap});

  final ProfileSummary profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Row(
            children: [
              AppAvatar(label: 'ST', imageUrl: profile.avatarUrl, size: 64),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '微信号: ${profile.wechatId}',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.qr_code_2_rounded,
                color: AppColors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: AppColors.outline),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  const _MenuSection({required this.items, required this.onTap});

  final List<ProfileMenuItem> items;
  final ValueChanged<ProfileMenuItem> onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.surfaceContainerLowest),
      child: Column(
        children: List<Widget>.generate(items.length, (index) {
          final item = items[index];
          return Column(
            children: [
              _MenuTile(item: item, onTap: () => onTap(item)),
              if (index != items.length - 1)
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 56,
                  color: AppColors.surfaceContainerLow,
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item, required this.onTap});

  final ProfileMenuItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconColor = parseHexColor(item.iconColorHex);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Icon(
                  AppIconMapper.resolve(item.iconKey),
                  color: iconColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.outline),
            ],
          ),
        ),
      ),
    );
  }
}
