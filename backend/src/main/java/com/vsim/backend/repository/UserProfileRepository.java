package com.vsim.backend.repository;

import com.vsim.backend.entity.UserProfileEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface UserProfileRepository extends JpaRepository<UserProfileEntity, Long> {

    Optional<UserProfileEntity> findByUserIdAndActiveTrue(String userId);

    List<UserProfileEntity> findByUserIdIn(Collection<String> userIds);
}
