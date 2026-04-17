import '../domain/models/contact_models.dart';
import '../domain/repositories/contacts_repository.dart';

class MockContactsRepository implements ContactsRepository {
  const MockContactsRepository();

  @override
  Future<ContactsPayload> load() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return const ContactsPayload(
      quickActions: [
        ContactQuickAction(
          key: 'new_friends',
          title: '新的朋友',
          iconKey: 'person_add',
        ),
        ContactQuickAction(key: 'groups', title: '群聊', iconKey: 'group'),
        ContactQuickAction(key: 'tags', title: '标签', iconKey: 'label'),
        ContactQuickAction(
          key: 'official_accounts',
          title: '公众号',
          iconKey: 'verified',
        ),
      ],
      groups: [
        ContactGroup(
          initial: 'A',
          contacts: [
            ContactItem(
              userId: 'u_3001',
              displayName: 'Alex Rivera',
              avatarUrl: 'https://cdn.example.com/avatar/alex.png',
              avatarText: 'AR',
              isVerified: false,
            ),
            ContactItem(
              userId: 'u_3002',
              displayName: 'Arthur Morgan',
              avatarUrl: 'https://cdn.example.com/avatar/arthur-morgan.png',
              avatarText: 'AM',
              isVerified: false,
            ),
          ],
        ),
        ContactGroup(
          initial: 'B',
          contacts: [
            ContactItem(
              userId: 'u_3003',
              displayName: 'Ben Thompson',
              avatarUrl: 'https://cdn.example.com/avatar/ben.png',
              avatarText: 'BT',
              isVerified: false,
            ),
            ContactItem(
              userId: 'u_3004',
              displayName: 'Bianca Sterling',
              avatarText: 'BS',
              isVerified: false,
            ),
          ],
        ),
        ContactGroup(
          initial: 'C',
          contacts: [
            ContactItem(
              userId: 'u_3005',
              displayName: 'Caitlin Vance',
              avatarUrl: 'https://cdn.example.com/avatar/caitlin.png',
              avatarText: 'CV',
              isVerified: false,
            ),
            ContactItem(
              userId: 'u_3006',
              displayName: 'Chris Miller',
              avatarUrl: 'https://cdn.example.com/avatar/chris.png',
              avatarText: 'CM',
              isVerified: false,
            ),
            ContactItem(
              userId: 'u_3007',
              displayName: 'Claire Deneuve',
              avatarUrl: 'https://cdn.example.com/avatar/claire.png',
              avatarText: 'CD',
              isVerified: false,
            ),
          ],
        ),
      ],
      indexList: [
        'A',
        'B',
        'C',
        'D',
        'E',
        'F',
        'G',
        'H',
        'I',
        'J',
        'K',
        'L',
        '#',
      ],
    );
  }
}
