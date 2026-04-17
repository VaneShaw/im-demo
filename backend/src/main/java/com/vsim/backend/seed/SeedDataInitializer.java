package com.vsim.backend.seed;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.vsim.backend.common.JsonMaps;
import com.vsim.backend.common.ShanghaiTime;
import com.vsim.backend.entity.ClientStatusConfigEntity;
import com.vsim.backend.entity.ContactRelationEntity;
import com.vsim.backend.entity.ConversationEntity;
import com.vsim.backend.entity.ConversationMemberEntity;
import com.vsim.backend.entity.ConversationMessageEntity;
import com.vsim.backend.entity.DiscoverHeroCardEntity;
import com.vsim.backend.entity.DiscoverModuleEntity;
import com.vsim.backend.entity.ProfileMenuEntryEntity;
import com.vsim.backend.entity.UserPresenceEntity;
import com.vsim.backend.entity.UserProfileEntity;
import com.vsim.backend.repository.ClientStatusConfigRepository;
import com.vsim.backend.repository.ContactRelationRepository;
import com.vsim.backend.repository.ConversationMemberRepository;
import com.vsim.backend.repository.ConversationMessageRepository;
import com.vsim.backend.repository.ConversationRepository;
import com.vsim.backend.repository.DiscoverHeroCardRepository;
import com.vsim.backend.repository.DiscoverModuleRepository;
import com.vsim.backend.repository.ProfileMenuEntryRepository;
import com.vsim.backend.repository.UserPresenceRepository;
import com.vsim.backend.repository.UserProfileRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

@Component
public class SeedDataInitializer implements ApplicationRunner {

    private final boolean seedEnabled;
    private final UserProfileRepository userProfileRepository;
    private final ContactRelationRepository contactRelationRepository;
    private final ConversationRepository conversationRepository;
    private final ConversationMemberRepository conversationMemberRepository;
    private final ConversationMessageRepository conversationMessageRepository;
    private final UserPresenceRepository userPresenceRepository;
    private final DiscoverModuleRepository discoverModuleRepository;
    private final DiscoverHeroCardRepository discoverHeroCardRepository;
    private final ProfileMenuEntryRepository profileMenuEntryRepository;
    private final ClientStatusConfigRepository clientStatusConfigRepository;
    private final ObjectMapper objectMapper;

    public SeedDataInitializer(
        @Value("${app.seed.enabled:true}") boolean seedEnabled,
        UserProfileRepository userProfileRepository,
        ContactRelationRepository contactRelationRepository,
        ConversationRepository conversationRepository,
        ConversationMemberRepository conversationMemberRepository,
        ConversationMessageRepository conversationMessageRepository,
        UserPresenceRepository userPresenceRepository,
        DiscoverModuleRepository discoverModuleRepository,
        DiscoverHeroCardRepository discoverHeroCardRepository,
        ProfileMenuEntryRepository profileMenuEntryRepository,
        ClientStatusConfigRepository clientStatusConfigRepository,
        ObjectMapper objectMapper
    ) {
        this.seedEnabled = seedEnabled;
        this.userProfileRepository = userProfileRepository;
        this.contactRelationRepository = contactRelationRepository;
        this.conversationRepository = conversationRepository;
        this.conversationMemberRepository = conversationMemberRepository;
        this.conversationMessageRepository = conversationMessageRepository;
        this.userPresenceRepository = userPresenceRepository;
        this.discoverModuleRepository = discoverModuleRepository;
        this.discoverHeroCardRepository = discoverHeroCardRepository;
        this.profileMenuEntryRepository = profileMenuEntryRepository;
        this.clientStatusConfigRepository = clientStatusConfigRepository;
        this.objectMapper = objectMapper;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) throws Exception {
        if (!seedEnabled || userProfileRepository.count() > 0) {
            return;
        }

        LocalDateTime createdAt = ShanghaiTime.parse("2026-04-17T09:00:00+08:00");
        seedUsers(createdAt);
        seedContacts(createdAt);
        seedConversations(createdAt);
        seedMembers(createdAt);
        seedMessages(createdAt);
        seedPresence(createdAt);
        seedDiscover(createdAt);
        seedProfileMenu(createdAt);
        seedClientStatus(createdAt);
    }

    private void seedUsers(LocalDateTime timestamp) {
        userProfileRepository.saveAll(List.of(
            user("u_10001", "Stitch 设计师", "Stitch_001", "https://cdn.example.com/avatar/me.png", "设", "https://cdn.example.com/qrcode/me.png", timestamp),
            user("u_2001", "朱莉安·索恩", "Julian_001", "https://cdn.example.com/avatar/julian.png", "朱", null, timestamp),
            user("u_2002", "Elena Rodriguez", "Elena_001", "https://cdn.example.com/avatar/elena.png", "E", null, timestamp),
            user("u_2003", "Arthur Vance", "Arthur_001", "https://cdn.example.com/avatar/arthur.png", "A", null, timestamp),
            user("u_2004", "Sasha Grey", "Sasha_001", "https://cdn.example.com/avatar/sasha.png", "S", null, timestamp),
            user("u_3001", "Alex Rivera", "Alex_001", "https://cdn.example.com/avatar/alex.png", "AR", null, timestamp),
            user("u_3002", "Arthur Morgan", "ArthurMorgan_001", "https://cdn.example.com/avatar/arthur-morgan.png", "AM", null, timestamp),
            user("u_3003", "Ben Thompson", "Ben_001", "https://cdn.example.com/avatar/ben.png", "BT", null, timestamp),
            user("u_3004", "Bianca Sterling", "Bianca_001", null, "BS", null, timestamp),
            user("u_3005", "Caitlin Vance", "Caitlin_001", "https://cdn.example.com/avatar/caitlin.png", "CV", null, timestamp),
            user("u_3006", "Chris Miller", "Chris_001", "https://cdn.example.com/avatar/chris.png", "CM", null, timestamp),
            user("u_3007", "Claire Deneuve", "Claire_001", "https://cdn.example.com/avatar/claire.png", "CD", null, timestamp),
            user("u_3008", "Julian", "Julian_Group_001", "https://cdn.example.com/avatar/julian.png", "J", null, timestamp)
        ));
    }

    private void seedContacts(LocalDateTime timestamp) {
        contactRelationRepository.saveAll(List.of(
            contact("u_10001", "u_3001", timestamp),
            contact("u_10001", "u_3002", timestamp),
            contact("u_10001", "u_3003", timestamp),
            contact("u_10001", "u_3004", timestamp),
            contact("u_10001", "u_3005", timestamp),
            contact("u_10001", "u_3006", timestamp),
            contact("u_10001", "u_3007", timestamp)
        ));
    }

    private void seedConversations(LocalDateTime timestamp) {
        conversationRepository.saveAll(List.of(
            conversation("c_1001", "single", "朱莉安·索恩", "https://cdn.example.com/avatar/julian.png", "朱", 2, 215L, "m_10007", 215L, "你已开启当前会话的端到端加密提醒。", null, "2026-04-17T10:46:40+08:00", timestamp),
            conversation("c_1002", "single", "Elena Rodriguez", "https://cdn.example.com/avatar/elena.png", "E", 2, 11L, "m_20001", 11L, "很高兴叙旧！周五的画廊开幕式见。", null, "2026-04-16T19:20:00+08:00", timestamp),
            conversation("c_1003", "group", "设计庇护所集体", null, "设", 4, 88L, "m_30001", 88L, "看看我发现的这些新的玻璃拟态纹理。", "Julian", "2026-04-15T14:18:00+08:00", timestamp),
            conversation("c_1004", "single", "Arthur Vance", "https://cdn.example.com/avatar/arthur.png", "A", 2, 2L, "m_40001", 2L, "合同已签署并送达办公室。", null, "2026-01-12T09:10:00+08:00", timestamp),
            conversation("c_1005", "single", "Sasha Grey", "https://cdn.example.com/avatar/sasha.png", "S", 2, 3L, "m_50001", 3L, "[图片]", null, "2026-01-10T20:31:00+08:00", timestamp)
        ));
    }

    private void seedMembers(LocalDateTime timestamp) {
        conversationMemberRepository.saveAll(List.of(
            member("c_1001", "u_10001", false, false, false, 2, 213L, timestamp),
            member("c_1001", "u_2001", false, false, false, 0, 215L, timestamp),
            member("c_1002", "u_10001", false, false, false, 0, 11L, timestamp),
            member("c_1002", "u_2002", false, false, false, 0, 11L, timestamp),
            member("c_1003", "u_10001", true, false, true, 0, 88L, timestamp),
            member("c_1003", "u_3001", false, false, true, 0, 88L, timestamp),
            member("c_1003", "u_3002", false, false, true, 0, 88L, timestamp),
            member("c_1003", "u_3008", false, false, true, 0, 88L, timestamp),
            member("c_1004", "u_10001", false, false, false, 0, 2L, timestamp),
            member("c_1004", "u_2003", false, false, false, 0, 2L, timestamp),
            member("c_1005", "u_10001", false, true, false, 0, 3L, timestamp),
            member("c_1005", "u_2004", false, false, false, 0, 3L, timestamp)
        ));
    }

    private void seedMessages(LocalDateTime timestamp) throws Exception {
        conversationMessageRepository.saveAll(List.of(
            message("m_10001", "client_seed_001", "c_1001", 209L, "u_2001", "text", JsonMaps.of("text", JsonMaps.of("text", "你看到新圣殿项目的最终建筑渲染图了吗？我觉得色调分层效果非常完美。")), "2026-04-17T10:42:00+08:00", timestamp),
            message("m_10002", "client_seed_002", "c_1001", 210L, "u_10001", "text", JsonMaps.of("text", JsonMaps.of("text", "我刚刚看过了！“无缝”规则在大厅的应用让空间感变得非常有呼吸感。")), "2026-04-17T10:44:00+08:00", timestamp),
            message("m_10003", "client_seed_003", "c_1001", 211L, "u_2001", "text", JsonMaps.of("text", JsonMaps.of("text", "没错。这就是我们想要追求的“建筑耳语”。")), "2026-04-17T10:45:00+08:00", timestamp),
            message("m_10004", "client_seed_004", "c_1001", 212L, "u_2001", "text", JsonMaps.of("text", JsonMaps.of("text", "我们下午 2 点还要见面确定调色板吗？我想确保主容器绿色足够亮眼。")), "2026-04-17T10:45:20+08:00", timestamp),
            message("m_10005", "client_seed_005", "c_1001", 213L, "u_10001", "image", JsonMaps.of("image", JsonMaps.of("media_id", "media_1001", "url", "https://cdn.example.com/im/c_1001/2026/04/17/media_1001.jpg", "width", 1080, "height", 1440, "size", 245312)), "2026-04-17T10:46:05+08:00", timestamp),
            message("m_10006", "client_seed_006", "c_1001", 214L, "u_2001", "voice", JsonMaps.of("voice", JsonMaps.of("media_id", "media_2001", "url", "https://cdn.example.com/im/c_1001/2026/04/17/media_2001.m4a", "duration_ms", 8200, "size", 87321)), "2026-04-17T10:46:22+08:00", timestamp),
            message("m_10007", "client_seed_007", "c_1001", 215L, "u_system", "system", JsonMaps.of("system", JsonMaps.of("text", "你已开启当前会话的端到端加密提醒。")), "2026-04-17T10:46:40+08:00", timestamp),
            message("m_20001", "client_seed_201", "c_1002", 11L, "u_2002", "text", JsonMaps.of("text", JsonMaps.of("text", "很高兴叙旧！周五的画廊开幕式见。")), "2026-04-16T19:20:00+08:00", timestamp),
            message("m_30001", "client_seed_301", "c_1003", 88L, "u_3008", "text", JsonMaps.of("text", JsonMaps.of("text", "看看我发现的这些新的玻璃拟态纹理。")), "2026-04-15T14:18:00+08:00", timestamp),
            message("m_40001", "client_seed_401", "c_1004", 2L, "u_2003", "text", JsonMaps.of("text", JsonMaps.of("text", "合同已签署并送达办公室。")), "2026-01-12T09:10:00+08:00", timestamp),
            message("m_50001", "client_seed_501", "c_1005", 3L, "u_2004", "image", JsonMaps.of("image", JsonMaps.of("media_id", "media_3001", "url", "https://cdn.example.com/im/c_1005/2026/01/10/media_3001.jpg", "width", 960, "height", 1280, "size", 181024)), "2026-01-10T20:31:00+08:00", timestamp)
        ));
    }

    private void seedPresence(LocalDateTime timestamp) {
        userPresenceRepository.saveAll(List.of(
            presence("u_10001", "online", "2026-04-17T10:47:00+08:00", timestamp),
            presence("u_2001", "online", "2026-04-17T10:47:55+08:00", timestamp),
            presence("u_2002", "offline", "2026-04-16T19:20:00+08:00", timestamp),
            presence("u_2003", "offline", "2026-01-12T09:10:00+08:00", timestamp),
            presence("u_2004", "offline", "2026-01-10T20:31:00+08:00", timestamp)
        ));
    }

    private void seedDiscover(LocalDateTime timestamp) throws Exception {
        discoverModuleRepository.saveAll(List.of(
            discoverModule("moments", "朋友圈", "camera", "avatar_stack", null, JsonMaps.of("badge_avatar_urls", List.of("https://cdn.example.com/avatar/moments-1.png")), "/moments", 10, timestamp),
            discoverModule("scan", "扫一扫", "qr_code_scanner", null, null, Map.of(), "/scan", 20, timestamp),
            discoverModule("shake", "摇一摇", "vibration", null, null, Map.of(), "/shake", 30, timestamp),
            discoverModule("channels", "视频号", "live_tv", "dot", null, Map.of(), "/channels", 70, timestamp)
        ));

        DiscoverHeroCardEntity heroCard = new DiscoverHeroCardEntity();
        heroCard.setCardId("hero_20260417");
        heroCard.setClientPlatform("all");
        heroCard.setTitle("Architectural Whispers: The New Design Era");
        heroCard.setSubtitle("今日发现");
        heroCard.setImageUrl("https://cdn.example.com/discover/hero-20260417.png");
        heroCard.setButtonText("查看更多");
        heroCard.setTargetType("web");
        heroCard.setTargetValue("https://example.com/editorial/architectural-whispers");
        heroCard.setStatus("active");
        heroCard.setUpdatedAt(timestamp);
        discoverHeroCardRepository.save(heroCard);
    }

    private void seedProfileMenu(LocalDateTime timestamp) {
        profileMenuEntryRepository.saveAll(List.of(
            menu("service", "service", "服务", "payments", "#006d33", "/service", 10, timestamp),
            menu("feature", "favorites", "收藏", "favorite", "#ffb4aa", "/favorites", 20, timestamp),
            menu("feature", "moments", "朋友圈", "photo_library", "#006d33", "/moments", 30, timestamp),
            menu("feature", "wallet_cards", "卡包", "credit_card", "#45e17c", "/wallet/cards", 40, timestamp),
            menu("feature", "emoji_store", "表情", "sentiment_satisfied", "#ffda44", "/emoji", 50, timestamp),
            menu("settings", "settings", "设置", "settings", "#1a1c1c", "/profile/settings", 60, timestamp)
        ));
    }

    private void seedClientStatus(LocalDateTime timestamp) {
        ClientStatusConfigEntity config = new ClientStatusConfigEntity();
        config.setClientPlatform("ios");
        config.setEncrypted(true);
        config.setEncryptedLabel("Encrypted Sanctuary");
        config.setCurrentVersion("v8.0.45");
        config.setUpdatedAt(timestamp);
        clientStatusConfigRepository.save(config);
    }

    private UserProfileEntity user(String userId, String displayName, String wechatId, String avatarUrl, String avatarText, String qrCodeUrl, LocalDateTime timestamp) {
        UserProfileEntity entity = new UserProfileEntity();
        entity.setUserId(userId);
        entity.setDisplayName(displayName);
        entity.setWechatId(wechatId);
        entity.setAvatarUrl(avatarUrl);
        entity.setAvatarText(avatarText);
        entity.setQrCodeUrl(qrCodeUrl);
        entity.setProfileStatus(null);
        entity.setGender(0);
        entity.setRegion(null);
        entity.setActive(true);
        entity.setCreatedAt(timestamp);
        entity.setUpdatedAt(timestamp);
        return entity;
    }

    private ContactRelationEntity contact(String ownerUserId, String contactUserId, LocalDateTime timestamp) {
        ContactRelationEntity entity = new ContactRelationEntity();
        entity.setOwnerUserId(ownerUserId);
        entity.setContactUserId(contactUserId);
        entity.setAliasName(null);
        entity.setRelationStatus("active");
        entity.setSource("seed");
        entity.setStarred(false);
        entity.setCreatedAt(timestamp);
        entity.setUpdatedAt(timestamp);
        return entity;
    }

    private ConversationEntity conversation(
        String conversationId,
        String type,
        String title,
        String avatarUrl,
        String avatarText,
        int memberCount,
        long maxSeq,
        String lastMessageId,
        Long lastMessageSeq,
        String lastMessagePreview,
        String lastMessageSenderName,
        String lastMessageAt,
        LocalDateTime timestamp
    ) {
        ConversationEntity entity = new ConversationEntity();
        entity.setConversationId(conversationId);
        entity.setType(type);
        entity.setTitle(title);
        entity.setAvatarUrl(avatarUrl);
        entity.setAvatarText(avatarText);
        entity.setOwnerUserId("u_10001");
        entity.setMemberCount(memberCount);
        entity.setMaxSeq(maxSeq);
        entity.setLastMessageId(lastMessageId);
        entity.setLastMessageSeq(lastMessageSeq);
        entity.setLastMessagePreview(lastMessagePreview);
        entity.setLastMessageSenderName(lastMessageSenderName);
        entity.setLastMessageAt(ShanghaiTime.parse(lastMessageAt));
        entity.setCreatedAt(timestamp);
        entity.setUpdatedAt(timestamp);
        return entity;
    }

    private ConversationMemberEntity member(
        String conversationId,
        String userId,
        boolean pinned,
        boolean muted,
        boolean showReadReceipt,
        int unreadCount,
        long lastReadSeq,
        LocalDateTime timestamp
    ) {
        ConversationMemberEntity entity = new ConversationMemberEntity();
        entity.setConversationId(conversationId);
        entity.setUserId(userId);
        entity.setRole("member");
        entity.setDisplayNameOverride(null);
        entity.setPinned(pinned);
        entity.setMuted(muted);
        entity.setShowReadReceipt(showReadReceipt);
        entity.setUnreadCount(unreadCount);
        entity.setLastReadMessageSeq(lastReadSeq);
        entity.setJoinedAt(timestamp);
        entity.setCreatedAt(timestamp);
        entity.setUpdatedAt(timestamp);
        return entity;
    }

    private ConversationMessageEntity message(
        String messageId,
        String clientMsgId,
        String conversationId,
        long seq,
        String senderUserId,
        String messageType,
        Map<String, Object> content,
        String sentAt,
        LocalDateTime timestamp
    ) throws Exception {
        ConversationMessageEntity entity = new ConversationMessageEntity();
        entity.setMessageId(messageId);
        entity.setClientMsgId(clientMsgId);
        entity.setConversationId(conversationId);
        entity.setSeq(seq);
        entity.setSenderUserId(senderUserId);
        entity.setMessageType(messageType);
        entity.setContentJson(objectMapper.writeValueAsString(content));
        entity.setSendStatus("sent");
        entity.setSentAt(ShanghaiTime.parse(sentAt));
        entity.setCreatedAt(timestamp);
        entity.setUpdatedAt(timestamp);
        return entity;
    }

    private UserPresenceEntity presence(String userId, String status, String lastActiveAt, LocalDateTime timestamp) {
        UserPresenceEntity entity = new UserPresenceEntity();
        entity.setUserId(userId);
        entity.setStatus(status);
        entity.setDeviceType("ios");
        entity.setLastActiveAt(ShanghaiTime.parse(lastActiveAt));
        entity.setHeartbeatAt(ShanghaiTime.parse(lastActiveAt));
        entity.setCreatedAt(timestamp);
        entity.setUpdatedAt(timestamp);
        return entity;
    }

    private DiscoverModuleEntity discoverModule(
        String moduleKey,
        String title,
        String icon,
        String badgeType,
        Integer badgeCount,
        Map<String, Object> extJson,
        String route,
        int sort,
        LocalDateTime timestamp
    ) throws Exception {
        DiscoverModuleEntity entity = new DiscoverModuleEntity();
        entity.setModuleKey(moduleKey);
        entity.setClientPlatform("all");
        entity.setTitle(title);
        entity.setIcon(icon);
        entity.setBadgeType(badgeType);
        entity.setBadgeCount(badgeCount);
        entity.setExtJson(extJson.isEmpty() ? null : objectMapper.writeValueAsString(extJson));
        entity.setTargetType("route");
        entity.setTargetValue(route);
        entity.setVisible(true);
        entity.setSort(sort);
        entity.setUpdatedAt(timestamp);
        return entity;
    }

    private ProfileMenuEntryEntity menu(
        String groupKey,
        String entryKey,
        String title,
        String icon,
        String iconColor,
        String route,
        int sort,
        LocalDateTime timestamp
    ) {
        ProfileMenuEntryEntity entity = new ProfileMenuEntryEntity();
        entity.setEntryKey(entryKey);
        entity.setClientPlatform("all");
        entity.setGroupKey(groupKey);
        entity.setTitle(title);
        entity.setIcon(icon);
        entity.setIconColor(iconColor);
        entity.setTargetType("route");
        entity.setTargetValue(route);
        entity.setVisible(true);
        entity.setSort(sort);
        entity.setUpdatedAt(timestamp);
        return entity;
    }
}
