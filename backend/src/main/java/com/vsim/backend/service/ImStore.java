package com.vsim.backend.service;

import java.util.List;
import java.util.Map;
import java.util.Optional;

public interface ImStore {

    Optional<UserProfile> findUserByToken(String token);

    Map<String, Object> listConversations(String userId, String cursor, Integer pageSize, String keyword);

    Map<String, Object> getUnreadSummary(String userId);

    Map<String, Object> getConversationDetail(String userId, String conversationId);

    Map<String, Object> listMessages(String userId, String conversationId, String cursor, Integer pageSize);

    MutationResult sendTextMessage(String userId, Map<String, Object> requestBody);

    MutationResult markConversationRead(String userId, String conversationId, Map<String, Object> requestBody);

    Map<String, Object> listContacts(String userId, String keyword);

    Map<String, Object> searchContacts(String userId, String keyword);

    Map<String, Object> getMyProfile(String userId);

    Map<String, Object> getMyMenu();

    Map<String, Object> getMyClientStatus();

    Map<String, Object> listDiscoverModules();

    Map<String, Object> getDiscoverHeroCard();

    List<WsEvent> updatePresence(String userId, String status);
}
