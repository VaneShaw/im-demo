package com.vsim.backend.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.vsim.backend.common.ApiException;
import com.vsim.backend.common.ErrorCode;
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
import jakarta.transaction.Transactional;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;
import java.util.stream.Collectors;

@Service
public class JpaImStore implements ImStore {

    private static final TypeReference<Map<String, Object>> MAP_TYPE = new TypeReference<>() {
    };
    private static final List<String> CLIENT_PLATFORMS = List.of("all", "ios");
    private static final List<Map<String, Object>> QUICK_ACTIONS = List.of(
        JsonMaps.of("key", "new_friends", "title", "新的朋友", "icon", "person_add"),
        JsonMaps.of("key", "groups", "title", "群聊", "icon", "group"),
        JsonMaps.of("key", "tags", "title", "标签", "icon", "label"),
        JsonMaps.of("key", "official_accounts", "title", "公众号", "icon", "verified")
    );
    private static final List<String> INDEX_LIST = List.of("A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "#");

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
    private final Map<String, List<Long>> recentMessageWindows = new ConcurrentHashMap<>();
    private final AtomicLong nextMessageNumber = new AtomicLong(10100);

    public JpaImStore(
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
    public Optional<UserProfile> findUserByToken(String token) {
        if (token == null || token.isBlank()) {
            return Optional.empty();
        }

        String candidateUserId = token.startsWith("mock_token_")
            ? token.substring("mock_token_".length())
            : token;

        return userProfileRepository.findByUserIdAndActiveTrue(candidateUserId)
            .map(this::toUserProfile);
    }

    @Override
    public Map<String, Object> listConversations(String userId, String cursor, Integer pageSize, String keyword) {
        int offset = parseConversationCursor(cursor);
        int limit = normalizePageSize(pageSize, 20, 1, 50);
        String normalizedKeyword = normalizeKeyword(keyword);

        List<ConversationMemberEntity> selfMemberships = conversationMemberRepository.findByUserId(userId);
        List<String> conversationIds = selfMemberships.stream()
            .map(ConversationMemberEntity::getConversationId)
            .toList();

        Map<String, ConversationEntity> conversations = conversationRepository.findByConversationIdIn(conversationIds).stream()
            .collect(Collectors.toMap(ConversationEntity::getConversationId, conversation -> conversation));
        Map<String, List<ConversationMemberEntity>> membersByConversationId = conversationMemberRepository.findByConversationIdIn(conversationIds).stream()
            .collect(Collectors.groupingBy(ConversationMemberEntity::getConversationId));
        Set<String> counterpartIds = collectCounterpartIds(userId, conversations.values(), membersByConversationId);
        Map<String, UserPresenceEntity> presenceByUserId = userPresenceRepository.findByUserIdIn(counterpartIds).stream()
            .collect(Collectors.toMap(UserPresenceEntity::getUserId, presence -> presence));

        List<Map<String, Object>> items = selfMemberships.stream()
            .map(member -> buildConversationSummary(member, conversations.get(member.getConversationId()), membersByConversationId.get(member.getConversationId()), presenceByUserId, userId))
            .filter(summary -> summary != null && containsKeyword(Arrays.asList(
                summary.get("title"),
                summary.get("last_message_preview"),
                summary.get("last_message_sender_name")
            ), normalizedKeyword))
            .sorted((left, right) -> {
                boolean leftPinned = (Boolean) left.get("is_pinned");
                boolean rightPinned = (Boolean) right.get("is_pinned");
                if (leftPinned != rightPinned) {
                    return leftPinned ? -1 : 1;
                }
                LocalDateTime rightTime = parseDateTime((String) right.get("last_message_at"));
                LocalDateTime leftTime = parseDateTime((String) left.get("last_message_at"));
                return rightTime.compareTo(leftTime);
            })
            .toList();

        List<Map<String, Object>> pagedItems = items.subList(
            Math.min(offset, items.size()),
            Math.min(offset + limit, items.size())
        );

        return JsonMaps.of(
            "items", new ArrayList<>(pagedItems),
            "next_cursor", offset + limit < items.size() ? buildConversationCursor(offset + limit) : null
        );
    }

    @Override
    public Map<String, Object> getUnreadSummary(String userId) {
        List<ConversationMemberEntity> memberships = conversationMemberRepository.findByUserId(userId);
        int unreadConversationCount = 0;
        int totalUnreadCount = 0;

        for (ConversationMemberEntity member : memberships) {
            int unreadCount = member.getUnreadCount() == null ? 0 : member.getUnreadCount();
            if (unreadCount <= 0) {
                continue;
            }
            unreadConversationCount += 1;
            totalUnreadCount += unreadCount;
        }

        return JsonMaps.of(
            "unread_conversation_count", unreadConversationCount,
            "total_unread_count", totalUnreadCount
        );
    }

    @Override
    public Map<String, Object> getConversationDetail(String userId, String conversationId) {
        ConversationEntity conversation = requireConversationMember(userId, conversationId);
        ConversationMemberEntity selfMember = requireMember(conversationId, userId);
        UserProfileEntity counterpart = getCounterpartProfile(userId, conversationId);

        return JsonMaps.of(
            "conversation_id", conversation.getConversationId(),
            "type", conversation.getType(),
            "title", "single".equals(conversation.getType()) && counterpart != null ? counterpart.getDisplayName() : conversation.getTitle(),
            "avatar_url", "single".equals(conversation.getType()) && counterpart != null ? counterpart.getAvatarUrl() : conversation.getAvatarUrl(),
            "avatar_text", "single".equals(conversation.getType()) && counterpart != null ? counterpart.getAvatarText() : conversation.getAvatarText(),
            "member_count", conversation.getMemberCount(),
            "presence_status", resolvePresenceStatus(conversation, conversationId, userId),
            "encrypted", true,
            "settings", JsonMaps.of(
                "is_pinned", truthy(selfMember.getPinned()),
                "is_muted", truthy(selfMember.getMuted()),
                "show_read_receipt", truthy(selfMember.getShowReadReceipt())
            )
        );
    }

    @Override
    public Map<String, Object> listMessages(String userId, String conversationId, String cursor, Integer pageSize) {
        requireConversationMember(userId, conversationId);
        int limit = normalizePageSize(pageSize, 30, 1, 100);
        Integer beforeSeq = parseMessageCursor(cursor);
        List<ConversationMessageEntity> messages = conversationMessageRepository.findByConversationIdOrderBySeqAsc(conversationId);

        List<ConversationMessageEntity> visibleMessages;
        String nextCursor = null;
        if (beforeSeq != null) {
            List<ConversationMessageEntity> olderMessages = messages.stream()
                .filter(message -> message.getSeq() < beforeSeq)
                .toList();
            int fromIndex = Math.max(olderMessages.size() - limit, 0);
            visibleMessages = new ArrayList<>(olderMessages.subList(fromIndex, olderMessages.size()));
            if (olderMessages.size() > limit) {
                nextCursor = buildMessageCursor(visibleMessages.get(0).getSeq());
            }
        } else {
            int fromIndex = Math.max(messages.size() - limit, 0);
            visibleMessages = new ArrayList<>(messages.subList(fromIndex, messages.size()));
            if (!visibleMessages.isEmpty() && visibleMessages.get(0).getSeq() > 1) {
                nextCursor = buildMessageCursor(visibleMessages.get(0).getSeq() - 1);
            }
        }

        return JsonMaps.of(
            "items", visibleMessages.stream().map(this::toMessagePayload).toList(),
            "next_cursor", nextCursor
        );
    }

    @Override
    @Transactional
    public MutationResult sendTextMessage(String userId, Map<String, Object> requestBody) {
        String conversationId = stringValue(requestBody.get("conversation_id"));
        String clientMessageId = stringValue(requestBody.get("client_msg_id"));
        String text = stringValue(requestBody.get("text")).trim();

        if (conversationId.isBlank() || clientMessageId.isBlank() || text.isBlank() || clientMessageId.length() > 64 || text.length() > 4000) {
            throw new ApiException(ErrorCode.INVALID_PARAMS);
        }

        ensureSendRateLimit(userId, conversationId);
        ConversationEntity conversation = requireConversationMember(userId, conversationId);
        ConversationMessageEntity existing = conversationMessageRepository.findByConversationIdAndClientMsgId(conversationId, clientMessageId).orElse(null);
        if (existing != null) {
            String existingText = stringValue(readJsonMap(existing.getContentJson()).get("text") instanceof Map<?, ?> textMap ? ((Map<?, ?>) textMap).get("text") : null);
            if (!userId.equals(existing.getSenderUserId()) || !"text".equals(existing.getMessageType()) || !existingText.equals(text)) {
                throw new ApiException(ErrorCode.IDEMPOTENCY_CONFLICT);
            }
            return new MutationResult(buildSendAck(existing), List.of(
                new WsEvent(userId, "message.ack", JsonMaps.of(
                    "conversation_id", conversationId,
                    "client_msg_id", existing.getClientMsgId(),
                    "message_id", existing.getMessageId(),
                    "seq", existing.getSeq()
                ))
            ));
        }

        LocalDateTime now = ShanghaiTime.nowLocal();
        long nextSeq = (conversation.getMaxSeq() == null ? 0 : conversation.getMaxSeq()) + 1;

        ConversationMessageEntity message = new ConversationMessageEntity();
        message.setMessageId("m_" + nextMessageNumber.getAndIncrement());
        message.setClientMsgId(clientMessageId);
        message.setConversationId(conversationId);
        message.setSeq(nextSeq);
        message.setSenderUserId(userId);
        message.setMessageType("text");
        message.setContentJson(writeJson(JsonMaps.of("text", JsonMaps.of("text", text))));
        message.setSendStatus("sent");
        message.setSentAt(now);
        message.setCreatedAt(now);
        message.setUpdatedAt(now);
        conversationMessageRepository.save(message);

        conversation.setMaxSeq(nextSeq);
        conversation.setLastMessageId(message.getMessageId());
        conversation.setLastMessageSeq(nextSeq);
        conversation.setLastMessagePreview(clampText(text, 100));
        conversation.setLastMessageSenderName("group".equals(conversation.getType()) ? getSenderDisplayName(userId) : null);
        conversation.setLastMessageAt(now);
        conversation.setUpdatedAt(now);
        conversationRepository.save(conversation);

        List<ConversationMemberEntity> members = conversationMemberRepository.findByConversationId(conversationId);
        List<WsEvent> events = new ArrayList<>();
        for (ConversationMemberEntity member : members) {
            if (userId.equals(member.getUserId())) {
                member.setUnreadCount(0);
            } else {
                member.setUnreadCount((member.getUnreadCount() == null ? 0 : member.getUnreadCount()) + 1);
            }
            member.setUpdatedAt(now);
            events.add(new WsEvent(
                member.getUserId(),
                "conversation.updated",
                buildConversationUpdatedPayload(conversation, member)
            ));
        }
        conversationMemberRepository.saveAll(members);

        events.add(new WsEvent(
            userId,
            "message.ack",
            JsonMaps.of(
                "conversation_id", conversationId,
                "client_msg_id", clientMessageId,
                "message_id", message.getMessageId(),
                "seq", message.getSeq()
            )
        ));

        for (ConversationMemberEntity member : members) {
            if (userId.equals(member.getUserId())) {
                continue;
            }
            events.add(new WsEvent(
                member.getUserId(),
                "message.new",
                JsonMaps.of(
                    "conversation_id", conversationId,
                    "message", toMessagePayload(message)
                )
            ));
        }

        return new MutationResult(buildSendAck(message), events);
    }

    @Override
    @Transactional
    public MutationResult markConversationRead(String userId, String conversationId, Map<String, Object> requestBody) {
        long lastReadSeq = longValue(requestBody.get("last_read_seq"));
        if (lastReadSeq < 0) {
            throw new ApiException(ErrorCode.INVALID_PARAMS);
        }

        ConversationEntity conversation = requireConversationMember(userId, conversationId);
        ConversationMemberEntity member = requireMember(conversationId, userId);
        long clampedSeq = Math.min(lastReadSeq, conversation.getMaxSeq() == null ? 0 : conversation.getMaxSeq());
        member.setLastReadMessageSeq(Math.max(nullToZero(member.getLastReadMessageSeq()), clampedSeq));
        member.setUnreadCount(countUnreadMessages(userId, conversationId, member.getLastReadMessageSeq()));
        member.setUpdatedAt(ShanghaiTime.nowLocal());
        conversationMemberRepository.save(member);

        List<WsEvent> events = new ArrayList<>();
        events.add(new WsEvent(
            userId,
            "conversation.updated",
            buildConversationUpdatedPayload(conversation, member)
        ));

        if (truthy(member.getShowReadReceipt())) {
            for (ConversationMemberEntity conversationMember : conversationMemberRepository.findByConversationId(conversationId)) {
                if (userId.equals(conversationMember.getUserId())) {
                    continue;
                }
                events.add(new WsEvent(
                    conversationMember.getUserId(),
                    "message.read",
                    JsonMaps.of(
                        "conversation_id", conversationId,
                        "user_id", userId,
                        "last_read_seq", member.getLastReadMessageSeq()
                    )
                ));
            }
        }

        return new MutationResult(
            JsonMaps.of(
                "conversation_id", conversationId,
                "last_read_seq", member.getLastReadMessageSeq(),
                "unread_count", member.getUnreadCount()
            ),
            events
        );
    }

    @Override
    public Map<String, Object> listContacts(String userId, String keyword) {
        List<Map<String, Object>> contacts = filterContacts(userId, keyword);
        Map<String, List<Map<String, Object>>> grouped = new LinkedHashMap<>();
        for (Map<String, Object> contact : contacts) {
            grouped.computeIfAbsent(String.valueOf(contact.get("initial")), ignored -> new ArrayList<>())
                .add(JsonMaps.of(
                    "user_id", contact.get("user_id"),
                    "display_name", contact.get("display_name"),
                    "avatar_url", contact.get("avatar_url"),
                    "avatar_text", contact.get("avatar_text"),
                    "is_verified", contact.get("is_verified")
                ));
        }

        List<Map<String, Object>> groups = new ArrayList<>();
        grouped.forEach((initial, items) -> groups.add(JsonMaps.of("initial", initial, "contacts", items)));

        return JsonMaps.of(
            "quick_actions", QUICK_ACTIONS,
            "groups", groups,
            "index_list", INDEX_LIST
        );
    }

    @Override
    public Map<String, Object> searchContacts(String userId, String keyword) {
        return JsonMaps.of(
            "items",
            filterContacts(userId, keyword).stream()
                .map(contact -> JsonMaps.of(
                    "user_id", contact.get("user_id"),
                    "display_name", contact.get("display_name"),
                    "avatar_url", contact.get("avatar_url"),
                    "avatar_text", contact.get("avatar_text"),
                    "is_verified", contact.get("is_verified")
                ))
                .toList()
        );
    }

    @Override
    public Map<String, Object> getMyProfile(String userId) {
        UserProfileEntity entity = userProfileRepository.findByUserIdAndActiveTrue(userId)
            .orElseThrow(() -> new ApiException(ErrorCode.TOKEN_INVALID));
        return JsonMaps.of(
            "user_id", entity.getUserId(),
            "display_name", entity.getDisplayName(),
            "wechat_id", entity.getWechatId(),
            "avatar_url", entity.getAvatarUrl(),
            "qr_code_url", entity.getQrCodeUrl()
        );
    }

    @Override
    public Map<String, Object> getMyMenu() {
        List<ProfileMenuEntryEntity> entries = profileMenuEntryRepository
            .findByClientPlatformInAndVisibleTrueOrderBySortAsc(CLIENT_PLATFORMS);
        Map<String, List<Map<String, Object>>> grouped = new LinkedHashMap<>();
        for (ProfileMenuEntryEntity entry : entries) {
            grouped.computeIfAbsent(entry.getGroupKey(), ignored -> new ArrayList<>())
                .add(JsonMaps.of(
                    "key", entry.getEntryKey(),
                    "title", entry.getTitle(),
                    "icon", entry.getIcon(),
                    "icon_color", entry.getIconColor(),
                    "target_type", entry.getTargetType(),
                    "target_value", entry.getTargetValue(),
                    "visible", truthy(entry.getVisible()),
                    "sort", entry.getSort()
                ));
        }

        List<Map<String, Object>> groups = new ArrayList<>();
        grouped.forEach((groupKey, items) -> groups.add(JsonMaps.of("group_key", groupKey, "items", items)));
        return JsonMaps.of("groups", groups);
    }

    @Override
    public Map<String, Object> getMyClientStatus() {
        ClientStatusConfigEntity config = clientStatusConfigRepository.findByClientPlatform("ios")
            .or(() -> clientStatusConfigRepository.findByClientPlatform("all"))
            .orElseThrow(() -> new ApiException(ErrorCode.CONFIG_FETCH_FAILED));

        return JsonMaps.of(
            "encrypted", truthy(config.getEncrypted()),
            "encrypted_label", config.getEncryptedLabel(),
            "current_version", config.getCurrentVersion()
        );
    }

    @Override
    public Map<String, Object> listDiscoverModules() {
        List<Map<String, Object>> items = discoverModuleRepository
            .findByClientPlatformInAndVisibleTrueOrderBySortAsc(CLIENT_PLATFORMS)
            .stream()
            .map(module -> {
                Map<String, Object> extMap = readJsonMap(module.getExtJson());
                return JsonMaps.of(
                    "key", module.getModuleKey(),
                    "title", module.getTitle(),
                    "icon", module.getIcon(),
                    "badge_type", module.getBadgeType(),
                    "badge_count", module.getBadgeCount(),
                    "badge_avatar_urls", extMap.get("badge_avatar_urls"),
                    "target_type", module.getTargetType(),
                    "target_value", module.getTargetValue(),
                    "visible", truthy(module.getVisible()),
                    "sort", module.getSort()
                );
            })
            .toList();
        return JsonMaps.of("items", items);
    }

    @Override
    public Map<String, Object> getDiscoverHeroCard() {
        LocalDateTime now = ShanghaiTime.nowLocal();
        DiscoverHeroCardEntity entity = discoverHeroCardRepository
            .findByClientPlatformInAndStatusOrderByUpdatedAtDesc(CLIENT_PLATFORMS, "active")
            .stream()
            .filter(card -> (card.getStartAt() == null || !card.getStartAt().isAfter(now))
                && (card.getEndAt() == null || !card.getEndAt().isBefore(now)))
            .findFirst()
            .orElseThrow(() -> new ApiException(ErrorCode.CONFIG_FETCH_FAILED));

        return JsonMaps.of(
            "card_id", entity.getCardId(),
            "title", entity.getTitle(),
            "subtitle", entity.getSubtitle(),
            "image_url", entity.getImageUrl(),
            "button_text", entity.getButtonText(),
            "target_type", entity.getTargetType(),
            "target_value", entity.getTargetValue()
        );
    }

    @Override
    @Transactional
    public List<WsEvent> updatePresence(String userId, String status) {
        LocalDateTime now = ShanghaiTime.nowLocal();
        UserPresenceEntity entity = userPresenceRepository.findByUserId(userId).orElseGet(() -> {
            UserPresenceEntity presence = new UserPresenceEntity();
            presence.setUserId(userId);
            presence.setCreatedAt(now);
            return presence;
        });
        entity.setStatus(status);
        entity.setLastActiveAt(now);
        entity.setHeartbeatAt(now);
        entity.setUpdatedAt(now);
        userPresenceRepository.save(entity);

        return listPresenceWatchers(userId).stream()
            .map(watcherId -> new WsEvent(
                watcherId,
                "presence.changed",
                JsonMaps.of(
                    "user_id", userId,
                    "status", entity.getStatus(),
                    "last_active_at", ShanghaiTime.format(entity.getLastActiveAt())
                )
            ))
            .toList();
    }

    private Map<String, Object> buildConversationSummary(
        ConversationMemberEntity selfMember,
        ConversationEntity conversation,
        List<ConversationMemberEntity> members,
        Map<String, UserPresenceEntity> presenceByUserId,
        String currentUserId
    ) {
        if (conversation == null) {
            return null;
        }

        return JsonMaps.of(
            "conversation_id", conversation.getConversationId(),
            "type", conversation.getType(),
            "title", conversation.getTitle(),
            "avatar_url", conversation.getAvatarUrl(),
            "avatar_text", conversation.getAvatarText(),
            "last_message_preview", conversation.getLastMessagePreview(),
            "last_message_sender_name", conversation.getLastMessageSenderName(),
            "last_message_at", ShanghaiTime.format(conversation.getLastMessageAt()),
            "unread_count", nullToZero(selfMember.getUnreadCount()),
            "is_pinned", truthy(selfMember.getPinned()),
            "is_muted", truthy(selfMember.getMuted()),
            "presence_status", resolvePresenceStatus(conversation, members, currentUserId, presenceByUserId)
        );
    }

    private String resolvePresenceStatus(
        ConversationEntity conversation,
        String conversationId,
        String currentUserId
    ) {
        List<ConversationMemberEntity> members = conversationMemberRepository.findByConversationId(conversationId);
        Set<String> counterpartIds = collectCounterpartIds(currentUserId, List.of(conversation), Map.of(conversationId, members));
        Map<String, UserPresenceEntity> presenceByUserId = userPresenceRepository.findByUserIdIn(counterpartIds).stream()
            .collect(Collectors.toMap(UserPresenceEntity::getUserId, presence -> presence));
        return resolvePresenceStatus(conversation, members, currentUserId, presenceByUserId);
    }

    private String resolvePresenceStatus(
        ConversationEntity conversation,
        List<ConversationMemberEntity> members,
        String currentUserId,
        Map<String, UserPresenceEntity> presenceByUserId
    ) {
        if (!"single".equals(conversation.getType()) || members == null) {
            return "offline";
        }

        return members.stream()
            .map(ConversationMemberEntity::getUserId)
            .filter(memberId -> !memberId.equals(currentUserId))
            .map(presenceByUserId::get)
            .filter(presence -> presence != null && presence.getStatus() != null)
            .map(UserPresenceEntity::getStatus)
            .findFirst()
            .orElse("offline");
    }

    private UserProfileEntity getCounterpartProfile(String currentUserId, String conversationId) {
        return conversationMemberRepository.findByConversationId(conversationId).stream()
            .map(ConversationMemberEntity::getUserId)
            .filter(memberId -> !memberId.equals(currentUserId))
            .findFirst()
            .flatMap(userProfileRepository::findByUserIdAndActiveTrue)
            .orElse(null);
    }

    private ConversationEntity requireConversationMember(String userId, String conversationId) {
        ConversationEntity conversation = conversationRepository.findByConversationId(conversationId)
            .orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
        if (conversationMemberRepository.findByConversationIdAndUserId(conversationId, userId).isEmpty()) {
            throw new ApiException(ErrorCode.PERMISSION_DENIED);
        }
        return conversation;
    }

    private ConversationMemberEntity requireMember(String conversationId, String userId) {
        return conversationMemberRepository.findByConversationIdAndUserId(conversationId, userId)
            .orElseThrow(() -> new ApiException(ErrorCode.PERMISSION_DENIED));
    }

    private Map<String, Object> buildSendAck(ConversationMessageEntity message) {
        return JsonMaps.of(
            "message_id", message.getMessageId(),
            "client_msg_id", message.getClientMsgId(),
            "conversation_id", message.getConversationId(),
            "seq", message.getSeq(),
            "sent_at", ShanghaiTime.format(message.getSentAt()),
            "send_status", message.getSendStatus()
        );
    }

    private Map<String, Object> buildConversationUpdatedPayload(ConversationEntity conversation, ConversationMemberEntity member) {
        return JsonMaps.of(
            "conversation_id", conversation.getConversationId(),
            "last_message_preview", conversation.getLastMessagePreview(),
            "last_message_at", ShanghaiTime.format(conversation.getLastMessageAt()),
            "unread_count", nullToZero(member.getUnreadCount())
        );
    }

    private Map<String, Object> toMessagePayload(ConversationMessageEntity entity) {
        return JsonMaps.of(
            "message_id", entity.getMessageId(),
            "client_msg_id", entity.getClientMsgId(),
            "seq", entity.getSeq(),
            "conversation_id", entity.getConversationId(),
            "sender_user_id", entity.getSenderUserId(),
            "message_type", entity.getMessageType(),
            "content", readJsonMap(entity.getContentJson()),
            "sent_at", ShanghaiTime.format(entity.getSentAt()),
            "send_status", entity.getSendStatus()
        );
    }

    private List<Map<String, Object>> filterContacts(String userId, String keyword) {
        String normalizedKeyword = normalizeKeyword(keyword);
        List<ContactRelationEntity> relations = contactRelationRepository.findByOwnerUserIdAndRelationStatus(userId, "active");
        Map<String, UserProfileEntity> usersById = userProfileRepository.findByUserIdIn(
            relations.stream().map(ContactRelationEntity::getContactUserId).toList()
        ).stream().collect(Collectors.toMap(UserProfileEntity::getUserId, user -> user));

        return relations.stream()
            .map(relation -> {
                UserProfileEntity user = usersById.get(relation.getContactUserId());
                if (user == null) {
                    return null;
                }
                String displayName = relation.getAliasName() != null && !relation.getAliasName().isBlank()
                    ? relation.getAliasName()
                    : user.getDisplayName();
                if (!containsKeyword(List.of(displayName), normalizedKeyword)) {
                    return null;
                }
                return JsonMaps.of(
                    "initial", buildInitial(displayName),
                    "user_id", user.getUserId(),
                    "display_name", displayName,
                    "avatar_url", user.getAvatarUrl(),
                    "avatar_text", user.getAvatarText(),
                    "is_verified", false
                );
            })
            .filter(contact -> contact != null)
            .sorted(Comparator.comparing(contact -> String.valueOf(contact.get("display_name"))))
            .toList();
    }

    private Set<String> listPresenceWatchers(String userId) {
        Set<String> watchers = new LinkedHashSet<>();
        contactRelationRepository.findByContactUserIdAndRelationStatus(userId, "active").forEach(
            relation -> watchers.add(relation.getOwnerUserId())
        );

        List<String> conversationIds = conversationMemberRepository.findByUserId(userId).stream()
            .map(ConversationMemberEntity::getConversationId)
            .toList();
        conversationMemberRepository.findByConversationIdIn(conversationIds).forEach(member -> {
            if (!userId.equals(member.getUserId())) {
                watchers.add(member.getUserId());
            }
        });
        return watchers;
    }

    private int countUnreadMessages(String userId, String conversationId, long lastReadSeq) {
        return (int) conversationMessageRepository.findByConversationIdOrderBySeqAsc(conversationId).stream()
            .filter(message -> message.getSeq() > lastReadSeq && !userId.equals(message.getSenderUserId()))
            .count();
    }

    private void ensureSendRateLimit(String userId, String conversationId) {
        long now = System.currentTimeMillis();
        long windowStart = now - 3_000L;
        String key = userId + ":" + conversationId;
        List<Long> timestamps = new ArrayList<>(recentMessageWindows.getOrDefault(key, List.of()));
        timestamps.removeIf(timestamp -> timestamp < windowStart);
        if (timestamps.size() >= 5) {
            throw new ApiException(ErrorCode.RATE_LIMITED);
        }
        timestamps.add(now);
        recentMessageWindows.put(key, timestamps);
    }

    private UserProfile toUserProfile(UserProfileEntity entity) {
        return new UserProfile(
            entity.getUserId(),
            entity.getDisplayName(),
            entity.getWechatId(),
            entity.getAvatarUrl(),
            entity.getAvatarText(),
            entity.getQrCodeUrl()
        );
    }

    private Set<String> collectCounterpartIds(
        String currentUserId,
        Collection<ConversationEntity> conversations,
        Map<String, List<ConversationMemberEntity>> membersByConversationId
    ) {
        Set<String> counterpartIds = new LinkedHashSet<>();
        for (ConversationEntity conversation : conversations) {
            if (!"single".equals(conversation.getType())) {
                continue;
            }
            List<ConversationMemberEntity> members = membersByConversationId.getOrDefault(conversation.getConversationId(), List.of());
            members.stream()
                .map(ConversationMemberEntity::getUserId)
                .filter(memberId -> !memberId.equals(currentUserId))
                .findFirst()
                .ifPresent(counterpartIds::add);
        }
        return counterpartIds;
    }

    private Map<String, Object> readJsonMap(String rawJson) {
        if (rawJson == null || rawJson.isBlank()) {
            return Map.of();
        }
        try {
            return objectMapper.readValue(rawJson, MAP_TYPE);
        } catch (Exception exception) {
            throw new IllegalStateException("Failed to parse JSON payload", exception);
        }
    }

    private String writeJson(Map<String, Object> value) {
        try {
            return objectMapper.writeValueAsString(value);
        } catch (Exception exception) {
            throw new IllegalStateException("Failed to serialize JSON payload", exception);
        }
    }

    private String buildInitial(String displayName) {
        if (displayName == null || displayName.isBlank()) {
            return "#";
        }
        char initial = Character.toUpperCase(displayName.charAt(0));
        return initial >= 'A' && initial <= 'Z' ? String.valueOf(initial) : "#";
    }

    private String getSenderDisplayName(String userId) {
        return userProfileRepository.findByUserIdAndActiveTrue(userId)
            .map(UserProfileEntity::getDisplayName)
            .orElse(userId);
    }

    private String normalizeKeyword(String keyword) {
        return keyword == null ? "" : keyword.trim().toLowerCase(Locale.ROOT);
    }

    private boolean containsKeyword(Collection<?> values, String keyword) {
        if (keyword == null || keyword.isBlank()) {
            return true;
        }
        return values.stream()
            .filter(value -> value != null)
            .map(Object::toString)
            .map(value -> value.toLowerCase(Locale.ROOT))
            .anyMatch(value -> value.contains(keyword));
    }

    private int normalizePageSize(Integer value, int fallback, int min, int max) {
        if (value == null) {
            return fallback;
        }
        return Math.max(min, Math.min(max, value));
    }

    private int parseConversationCursor(String cursor) {
        if (cursor == null || cursor.isBlank() || !cursor.startsWith("cursor_conv_")) {
            return 0;
        }
        return Integer.parseInt(cursor.substring("cursor_conv_".length()));
    }

    private Integer parseMessageCursor(String cursor) {
        if (cursor == null || cursor.isBlank() || !cursor.startsWith("cursor_msg_")) {
            return null;
        }
        return Integer.parseInt(cursor.substring("cursor_msg_".length()));
    }

    private String buildConversationCursor(int offset) {
        return "cursor_conv_" + String.format("%03d", offset);
    }

    private String buildMessageCursor(long beforeSeq) {
        return "cursor_msg_" + beforeSeq;
    }

    private String clampText(String value, int limit) {
        if (value.length() <= limit) {
            return value;
        }
        return value.substring(0, limit - 1) + "…";
    }

    private String stringValue(Object value) {
        return value == null ? "" : String.valueOf(value);
    }

    private long longValue(Object value) {
        if (value instanceof Number number) {
            return number.longValue();
        }
        if (value == null) {
            return -1;
        }
        try {
            return Long.parseLong(String.valueOf(value));
        } catch (NumberFormatException exception) {
            return -1;
        }
    }

    private int nullToZero(Integer value) {
        return value == null ? 0 : value;
    }

    private long nullToZero(Long value) {
        return value == null ? 0L : value;
    }

    private boolean truthy(Boolean value) {
        return Boolean.TRUE.equals(value);
    }

    private LocalDateTime parseDateTime(String isoValue) {
        return isoValue == null ? LocalDateTime.MIN : ShanghaiTime.parse(isoValue);
    }
}
