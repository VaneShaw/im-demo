import '../../../../core/network/app_api_client.dart';
import '../../domain/models/profile_models.dart';
import '../../domain/repositories/profile_repository.dart';

class RemoteProfileRepository implements ProfileRepository {
  RemoteProfileRepository({required AppApiClient apiClient})
    : _apiClient = apiClient;

  final AppApiClient _apiClient;

  @override
  Future<ProfilePayload> load() async {
    final responses = await Future.wait<dynamic>([
      _apiClient.get('/me/profile'),
      _apiClient.get('/me/menu'),
      _apiClient.get('/me/client-status'),
    ]);

    final profileData = responses[0] is Map<String, dynamic>
        ? responses[0] as Map<String, dynamic>
        : const <String, dynamic>{};
    final menuData = responses[1] is Map<String, dynamic>
        ? responses[1] as Map<String, dynamic>
        : const <String, dynamic>{};
    final statusData = responses[2] is Map<String, dynamic>
        ? responses[2] as Map<String, dynamic>
        : const <String, dynamic>{};

    return ProfilePayload(
      profile: _decodeProfile(profileData),
      groups: _decodeGroups(menuData['groups']),
      clientStatus: _decodeClientStatus(statusData),
    );
  }

  ProfileSummary _decodeProfile(Map<String, dynamic> json) {
    return ProfileSummary(
      userId: json['user_id']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      wechatId: json['wechat_id']?.toString() ?? '',
      avatarUrl: json['avatar_url']?.toString() ?? '',
      qrCodeUrl: json['qr_code_url']?.toString() ?? '',
    );
  }

  List<ProfileMenuGroup> _decodeGroups(Object? value) {
    final items = value is List<dynamic> ? value : const <dynamic>[];
    return items
        .map((item) {
          final json = item is Map<String, dynamic>
              ? item
              : const <String, dynamic>{};
          return ProfileMenuGroup(
            groupKey: json['group_key']?.toString() ?? '',
            items: _decodeItems(json['items']),
          );
        })
        .toList(growable: false);
  }

  List<ProfileMenuItem> _decodeItems(Object? value) {
    final items = value is List<dynamic> ? value : const <dynamic>[];
    return items
        .map((item) {
          final json = item is Map<String, dynamic>
              ? item
              : const <String, dynamic>{};
          return ProfileMenuItem(
            key: json['key']?.toString() ?? '',
            title: json['title']?.toString() ?? '',
            iconKey: json['icon']?.toString() ?? 'widgets',
            iconColorHex: json['icon_color']?.toString() ?? '#1A1C1C',
            targetType: json['target_type']?.toString() ?? 'route',
            targetValue: json['target_value']?.toString() ?? '',
            visible: json['visible'] as bool? ?? true,
            sort: (json['sort'] as num?)?.toInt() ?? 0,
          );
        })
        .toList(growable: false);
  }

  ClientStatus _decodeClientStatus(Map<String, dynamic> json) {
    return ClientStatus(
      encrypted: json['encrypted'] as bool? ?? false,
      encryptedLabel: json['encrypted_label']?.toString() ?? '',
      currentVersion: json['current_version']?.toString() ?? '',
    );
  }
}
