import '../domain/models/profile_models.dart';
import '../domain/repositories/profile_repository.dart';

class MockProfileRepository implements ProfileRepository {
  const MockProfileRepository();

  @override
  Future<ProfilePayload> load() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return const ProfilePayload(
      profile: ProfileSummary(
        userId: 'u_10001',
        displayName: 'Stitch 设计师',
        wechatId: 'Stitch_001',
        avatarUrl: 'https://cdn.example.com/avatar/me.png',
        qrCodeUrl: 'https://cdn.example.com/qrcode/me.png',
      ),
      groups: [
        ProfileMenuGroup(
          groupKey: 'service',
          items: [
            ProfileMenuItem(
              key: 'service',
              title: '服务',
              iconKey: 'payments',
              iconColorHex: '#006d33',
              targetType: 'route',
              targetValue: '/service',
              visible: true,
              sort: 10,
            ),
          ],
        ),
        ProfileMenuGroup(
          groupKey: 'feature',
          items: [
            ProfileMenuItem(
              key: 'favorites',
              title: '收藏',
              iconKey: 'favorite',
              iconColorHex: '#ffb4aa',
              targetType: 'route',
              targetValue: '/favorites',
              visible: true,
              sort: 20,
            ),
            ProfileMenuItem(
              key: 'moments',
              title: '朋友圈',
              iconKey: 'photo_library',
              iconColorHex: '#006d33',
              targetType: 'route',
              targetValue: '/moments',
              visible: true,
              sort: 30,
            ),
            ProfileMenuItem(
              key: 'wallet_cards',
              title: '卡包',
              iconKey: 'credit_card',
              iconColorHex: '#45e17c',
              targetType: 'route',
              targetValue: '/wallet/cards',
              visible: true,
              sort: 40,
            ),
            ProfileMenuItem(
              key: 'emoji_store',
              title: '表情',
              iconKey: 'sentiment_satisfied',
              iconColorHex: '#ffda44',
              targetType: 'route',
              targetValue: '/emoji',
              visible: true,
              sort: 50,
            ),
          ],
        ),
        ProfileMenuGroup(
          groupKey: 'settings',
          items: [
            ProfileMenuItem(
              key: 'settings',
              title: '设置',
              iconKey: 'settings',
              iconColorHex: '#1a1c1c',
              targetType: 'route',
              targetValue: '/profile/settings',
              visible: true,
              sort: 60,
            ),
          ],
        ),
      ],
      clientStatus: ClientStatus(
        encrypted: true,
        encryptedLabel: 'Encrypted Sanctuary',
        currentVersion: 'v8.0.45',
      ),
    );
  }
}
