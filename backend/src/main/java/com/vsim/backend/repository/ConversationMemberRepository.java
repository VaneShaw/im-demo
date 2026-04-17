package com.vsim.backend.repository;

import com.vsim.backend.entity.ConversationMemberEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface ConversationMemberRepository extends JpaRepository<ConversationMemberEntity, Long> {

    List<ConversationMemberEntity> findByUserId(String userId);

    List<ConversationMemberEntity> findByConversationId(String conversationId);

    List<ConversationMemberEntity> findByConversationIdIn(Collection<String> conversationIds);

    Optional<ConversationMemberEntity> findByConversationIdAndUserId(String conversationId, String userId);
}
