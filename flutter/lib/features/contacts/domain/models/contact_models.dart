class ContactsPayload {
  const ContactsPayload({
    required this.quickActions,
    required this.groups,
    required this.indexList,
  });

  final List<ContactQuickAction> quickActions;
  final List<ContactGroup> groups;
  final List<String> indexList;
}

class ContactQuickAction {
  const ContactQuickAction({
    required this.key,
    required this.title,
    required this.iconKey,
  });

  final String key;
  final String title;
  final String iconKey;
}

class ContactGroup {
  const ContactGroup({required this.initial, required this.contacts});

  final String initial;
  final List<ContactItem> contacts;
}

class ContactItem {
  const ContactItem({
    required this.userId,
    required this.displayName,
    required this.avatarText,
    required this.isVerified,
    this.avatarUrl,
  });

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final String avatarText;
  final bool isVerified;
}
