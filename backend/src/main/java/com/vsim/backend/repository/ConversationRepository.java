package com.vsim.backend.repository;

import com.vsim.backend.entity.ConversationEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface ConversationRepository extends JpaRepository<ConversationEntity, Long> {

    Optional<ConversationEntity> findByConversationId(String conversationId);

    List<ConversationEntity> findByConversationIdIn(Collection<String> conversationIds);
}
