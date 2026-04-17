import '../domain/models/discover_models.dart';
import '../domain/repositories/discover_repository.dart';

class MockDiscoverRepository implements DiscoverRepository {
  const MockDiscoverRepository();

  @override
  Future<DiscoverPayload> load() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return const DiscoverPayload(
      entries: [
        DiscoverEntry(
          key: 'moments',
          title: '朋友圈',
          iconKey: 'camera',
          badgeType: 'avatar_stack',
          badgeAvatarUrls: ['https://cdn.example.com/avatar/moments-1.png'],
          targetType: 'route',
          targetValue: '/moments',
          visible: true,
          sort: 10,
        ),
        DiscoverEntry(
          key: 'scan',
          title: '扫一扫',
          iconKey: 'qr_code_scanner',
          targetType: 'route',
          targetValue: '/scan',
          visible: true,
          sort: 20,
        ),
        DiscoverEntry(
          key: 'shake',
          title: '摇一摇',
          iconKey: 'vibration',
          targetType: 'route',
          targetValue: '/shake',
          visible: true,
          sort: 30,
        ),
        DiscoverEntry(
          key: 'look',
          title: '看一看',
          iconKey: 'newspaper',
          targetType: 'route',
          targetValue: '/look',
          visible: true,
          sort: 40,
        ),
        DiscoverEntry(
          key: 'search_all',
          title: '搜一搜',
          iconKey: 'search',
          targetType: 'route',
          targetValue: '/search-all',
          visible: true,
          sort: 50,
        ),
        DiscoverEntry(
          key: 'nearby',
          title: '附近的人',
          iconKey: 'near_me',
          targetType: 'route',
          targetValue: '/nearby',
          visible: true,
          sort: 60,
        ),
        DiscoverEntry(
          key: 'channels',
          title: '视频号',
          iconKey: 'live_tv',
          badgeType: 'dot',
          targetType: 'route',
          targetValue: '/channels',
          visible: true,
          sort: 70,
        ),
        DiscoverEntry(
          key: 'mini_program',
          title: '小程序',
          iconKey: 'widgets',
          targetType: 'route',
          targetValue: '/mini-program',
          visible: true,
          sort: 80,
        ),
      ],
      heroCard: DiscoverHeroCard(
        title: 'Architectural Whispers: The New Design Era',
        subtitle: '今日发现',
        imageUrl: 'https://cdn.example.com/discover/hero-20260417.png',
        buttonText: '查看更多',
        targetType: 'web',
        targetValue: 'https://example.com/editorial/architectural-whispers',
      ),
    );
  }
}
