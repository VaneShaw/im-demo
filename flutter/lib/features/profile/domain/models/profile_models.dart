class ProfilePayload {
  const ProfilePayload({
    required this.profile,
    required this.groups,
    required this.clientStatus,
  });

  final ProfileSummary profile;
  final List<ProfileMenuGroup> groups;
  final ClientStatus clientStatus;
}

class ProfileSummary {
  const ProfileSummary({
    required this.userId,
    required this.displayName,
    required this.wechatId,
    required this.avatarUrl,
    required this.qrCodeUrl,
  });

  final String userId;
  final String displayName;
  final String wechatId;
  final String avatarUrl;
  final String qrCodeUrl;
}

class ProfileMenuGroup {
  const ProfileMenuGroup({required this.groupKey, required this.items});

  final String groupKey;
  final List<ProfileMenuItem> items;
}

class ProfileMenuItem {
  const ProfileMenuItem({
    required this.key,
    required this.title,
    required this.iconKey,
    required this.iconColorHex,
    required this.targetType,
    required this.targetValue,
    required this.visible,
    required this.sort,
  });

  final String key;
  final String title;
  final String iconKey;
  final String iconColorHex;
  final String targetType;
  final String targetValue;
  final bool visible;
  final int sort;
}

class ClientStatus {
  const ClientStatus({
    required this.encrypted,
    required this.encryptedLabel,
    required this.currentVersion,
  });

  final bool encrypted;
  final String encryptedLabel;
  final String currentVersion;
}
