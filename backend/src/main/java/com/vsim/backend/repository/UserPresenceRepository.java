package com.vsim.backend.repository;

import com.vsim.backend.entity.UserPresenceEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface UserPresenceRepository extends JpaRepository<UserPresenceEntity, Long> {

    Optional<UserPresenceEntity> findByUserId(String userId);

    List<UserPresenceEntity> findByUserIdIn(Collection<String> userIds);
}
