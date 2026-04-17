import '../../../../core/network/app_api_client.dart';
import '../../domain/models/discover_models.dart';
import '../../domain/repositories/discover_repository.dart';

class RemoteDiscoverRepository implements DiscoverRepository {
  RemoteDiscoverRepository({required AppApiClient apiClient})
    : _apiClient = apiClient;

  final AppApiClient _apiClient;

  @override
  Future<DiscoverPayload> load() async {
    final responses = await Future.wait<dynamic>([
      _apiClient.get('/discover/modules'),
      _apiClient.get('/discover/hero-card'),
    ]);

    final modulesData = responses[0] is Map<String, dynamic>
        ? responses[0] as Map<String, dynamic>
        : const <String, dynamic>{};
    final heroData = responses[1] is Map<String, dynamic>
        ? responses[1] as Map<String, dynamic>
        : const <String, dynamic>{};

    return DiscoverPayload(
      entries: _decodeEntries(modulesData['items']),
      heroCard: _decodeHeroCard(heroData),
    );
  }

  List<DiscoverEntry> _decodeEntries(Object? value) {
    final items = value is List<dynamic> ? value : const <dynamic>[];
    return items
        .map((item) {
          final json = item is Map<String, dynamic>
              ? item
              : const <String, dynamic>{};
          return DiscoverEntry(
            key: json['key']?.toString() ?? '',
            title: json['title']?.toString() ?? '',
            iconKey: json['icon']?.toString() ?? 'widgets',
            badgeType: json['badge_type']?.toString(),
            badgeCount: (json['badge_count'] as num?)?.toInt(),
            badgeAvatarUrls: _decodeAvatarUrls(json['badge_avatar_urls']),
            targetType: json['target_type']?.toString() ?? 'route',
            targetValue: json['target_value']?.toString() ?? '',
            visible: json['visible'] as bool? ?? true,
            sort: (json['sort'] as num?)?.toInt() ?? 0,
          );
        })
        .toList(growable: false);
  }

  List<String>? _decodeAvatarUrls(Object? value) {
    final items = value is List<dynamic>
        ? value.map((item) => item.toString()).toList(growable: false)
        : const <String>[];
    if (items.isEmpty) {
      return null;
    }
    return items;
  }

  DiscoverHeroCard _decodeHeroCard(Map<String, dynamic> json) {
    return DiscoverHeroCard(
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      imageUrl: json['image_url']?.toString() ?? '',
      buttonText: json['button_text']?.toString() ?? '查看更多',
      targetType: json['target_type']?.toString() ?? 'route',
      targetValue: json['target_value']?.toString() ?? '',
    );
  }
}
