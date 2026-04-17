import '../../../../core/network/app_api_client.dart';
import '../../domain/models/contact_models.dart';
import '../../domain/repositories/contacts_repository.dart';

class RemoteContactsRepository implements ContactsRepository {
  RemoteContactsRepository({required AppApiClient apiClient})
    : _apiClient = apiClient;

  final AppApiClient _apiClient;

  @override
  Future<ContactsPayload> load() async {
    final data = await _apiClient.get('/contacts');
    final payload = data is Map<String, dynamic>
        ? data
        : const <String, dynamic>{};

    final groups = _decodeGroups(payload['groups']);
    return ContactsPayload(
      quickActions: _decodeQuickActions(payload['quick_actions']),
      groups: groups,
      indexList: _decodeIndexList(payload['index_list'], groups),
    );
  }

  List<ContactQuickAction> _decodeQuickActions(Object? value) {
    final items = value is List<dynamic> ? value : const <dynamic>[];
    return items
        .map((item) {
          final json = item is Map<String, dynamic>
              ? item
              : const <String, dynamic>{};
          return ContactQuickAction(
            key: json['key']?.toString() ?? '',
            title: json['title']?.toString() ?? '',
            iconKey: json['icon']?.toString() ?? 'widgets',
          );
        })
        .toList(growable: false);
  }

  List<ContactGroup> _decodeGroups(Object? value) {
    final items = value is List<dynamic> ? value : const <dynamic>[];
    return items
        .map((item) {
          final json = item is Map<String, dynamic>
              ? item
              : const <String, dynamic>{};
          return ContactGroup(
            initial: json['initial']?.toString() ?? '#',
            contacts: _decodeContacts(json['contacts']),
          );
        })
        .toList(growable: false);
  }

  List<ContactItem> _decodeContacts(Object? value) {
    final items = value is List<dynamic> ? value : const <dynamic>[];
    return items
        .map((item) {
          final json = item is Map<String, dynamic>
              ? item
              : const <String, dynamic>{};
          final displayName = json['display_name']?.toString() ?? '';
          final avatarText =
              json['avatar_text']?.toString() ??
              (displayName.isEmpty ? '?' : displayName.substring(0, 1));

          return ContactItem(
            userId: json['user_id']?.toString() ?? '',
            displayName: displayName,
            avatarUrl: json['avatar_url']?.toString(),
            avatarText: avatarText,
            isVerified: json['is_verified'] as bool? ?? false,
          );
        })
        .toList(growable: false);
  }

  List<String> _decodeIndexList(Object? value, List<ContactGroup> groups) {
    final items = value is List<dynamic>
        ? value.map((item) => item.toString()).toList(growable: false)
        : const <String>[];
    if (items.isNotEmpty) {
      return items;
    }
    return groups.map((group) => group.initial).toList(growable: false);
  }
}
