import 'package:flutter/material.dart';

import '../../../../app/dependencies/app_scope.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/app_icon_mapper.dart';
import '../../../common/presentation/widgets/app_avatar.dart';
import '../../../common/presentation/widgets/app_empty_state.dart';
import '../../../common/presentation/widgets/app_top_bar.dart';
import '../../domain/models/discover_models.dart';

class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  late Future<DiscoverPayload> _future;
  bool _didInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) {
      return;
    }

    _future = AppScope.of(context).discoverRepository.load();
    _didInit = true;
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceContainerLow,
      child: Column(
        children: [
          AppTopBar(
            title: '发现',
            height: 64,
            titleStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
            leading: IconButton(
              onPressed: () => _showPlaceholder('搜索入口先保留视觉位置。'),
              icon: const Icon(Icons.search_rounded, color: AppColors.primary),
            ),
            actions: [
              IconButton(
                onPressed: () => _showPlaceholder('更多发现入口将在 P1 接入。'),
                icon: const Icon(Icons.add_rounded, color: AppColors.primary),
              ),
            ],
          ),
          Expanded(
            child: FutureBuilder<DiscoverPayload>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError || snapshot.data == null) {
                  return const AppEmptyState(
                    title: '发现页加载失败',
                    message: '发现页接口暂时不可用，请稍后重试。',
                    icon: Icons.explore_off_rounded,
                  );
                }

                final data = snapshot.data!;
                final entries = [...data.entries]
                  ..sort((left, right) => left.sort.compareTo(right.sort));

                return ListView(
                  padding: const EdgeInsets.only(top: 8, bottom: 104),
                  children: [
                    _SectionList(
                      entries: entries.take(1).toList(),
                      onTap: _showEntry,
                    ),
                    const SizedBox(height: 8),
                    _SectionList(
                      entries: entries.skip(1).take(2).toList(),
                      onTap: _showEntry,
                    ),
                    const SizedBox(height: 8),
                    _SectionList(
                      entries: entries.skip(3).take(2).toList(),
                      onTap: _showEntry,
                    ),
                    const SizedBox(height: 8),
                    _SectionList(
                      entries: entries.skip(5).take(2).toList(),
                      onTap: _showEntry,
                    ),
                    const SizedBox(height: 8),
                    _SectionList(
                      entries: entries.skip(7).toList(),
                      onTap: _showEntry,
                    ),
                    const SizedBox(height: 44),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        data.heroCard.subtitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: AppColors.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _HeroCard(
                        card: data.heroCard,
                        onTap: () => _showPlaceholder(
                          'Hero 卡片目标 ${data.heroCard.targetValue} 暂未接入。',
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

  void _showEntry(DiscoverEntry item) {
    _showPlaceholder('${item.title} 跳转目标 ${item.targetValue} 暂未接入。');
  }

  void _showPlaceholder(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SectionList extends StatelessWidget {
  const _SectionList({required this.entries, required this.onTap});

  final List<DiscoverEntry> entries;
  final ValueChanged<DiscoverEntry> onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.surfaceContainerLowest),
      child: Column(
        children: List<Widget>.generate(entries.length, (index) {
          final item = entries[index];
          return Column(
            children: [
              _DiscoverTile(item: item, onTap: () => onTap(item)),
              if (index != entries.length - 1)
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 64,
                  color: AppColors.surfaceContainerLow,
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _DiscoverTile extends StatelessWidget {
  const _DiscoverTile({required this.item, required this.onTap});

  final DiscoverEntry item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconColor = switch (item.key) {
      'moments' => const Color(0xFFF26D78),
      'scan' => AppColors.primary,
      'shake' => const Color(0xFF4C8BF5),
      'look' => const Color(0xFFD5A11E),
      'search_all' => const Color(0xFFE07A3F),
      'nearby' => const Color(0xFF39A8C2),
      'channels' => const Color(0xFFE8494F),
      'mini_program' => const Color(0xFF5A6FE8),
      _ => AppColors.primary,
    };
    final iconBg = switch (item.key) {
      'moments' => null,
      'scan' => AppColors.primary.withValues(alpha: 0.1),
      'shake' => const Color(0xFFEAF1FF),
      'look' => const Color(0xFFFFF6D8),
      'search_all' => const Color(0xFFFFEFE2),
      'nearby' => const Color(0xFFE8FAFC),
      'channels' => const Color(0xFFFFECEE),
      'mini_program' => const Color(0xFFEEF1FF),
      _ => AppColors.surfaceContainerLow,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: item.key == 'moments'
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF28A5A), Color(0xFFE9587E)],
                        )
                      : null,
                  color: item.key == 'moments' ? null : iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  AppIconMapper.resolve(item.iconKey),
                  color: item.key == 'moments' ? Colors.white : iconColor,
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
              if (item.badgeType == 'avatar_stack')
                Stack(
                  clipBehavior: Clip.none,
                  children: const [
                    AppAvatar(label: 'J', size: 32),
                    Positioned(
                      top: -2,
                      right: -2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFFE5484D),
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox(width: 10, height: 10),
                      ),
                    ),
                  ],
                ),
              if (item.badgeType == 'dot')
                const DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.unread,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(width: 8, height: 8),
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

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.card, required this.onTap});

  final DiscoverHeroCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 192,
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF132523),
                      Color(0xFF1F3834),
                      Color(0xFF0E1413),
                    ],
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    card.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onTap,
                child: Text(card.buttonText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
