class DiscoverPayload {
  const DiscoverPayload({required this.entries, required this.heroCard});

  final List<DiscoverEntry> entries;
  final DiscoverHeroCard heroCard;
}

class DiscoverEntry {
  const DiscoverEntry({
    required this.key,
    required this.title,
    required this.iconKey,
    required this.targetType,
    required this.targetValue,
    required this.visible,
    required this.sort,
    this.badgeType,
    this.badgeCount,
    this.badgeAvatarUrls,
  });

  final String key;
  final String title;
  final String iconKey;
  final String? badgeType;
  final int? badgeCount;
  final List<String>? badgeAvatarUrls;
  final String targetType;
  final String targetValue;
  final bool visible;
  final int sort;
}

class DiscoverHeroCard {
  const DiscoverHeroCard({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.buttonText,
    required this.targetType,
    required this.targetValue,
  });

  final String title;
  final String subtitle;
  final String imageUrl;
  final String buttonText;
  final String targetType;
  final String targetValue;
}
