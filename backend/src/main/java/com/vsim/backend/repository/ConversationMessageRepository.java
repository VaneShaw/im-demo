package com.vsim.backend.repository;

import com.vsim.backend.entity.ConversationMessageEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ConversationMessageRepository extends JpaRepository<ConversationMessageEntity, Long> {

    List<ConversationMessageEntity> findByConversationIdOrderBySeqAsc(String conversationId);

    Optional<ConversationMessageEntity> findByConversationIdAndClientMsgId(String conversationId, String clientMsgId);
}
