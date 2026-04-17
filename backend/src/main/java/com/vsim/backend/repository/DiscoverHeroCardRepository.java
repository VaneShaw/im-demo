package com.vsim.backend.repository;

import com.vsim.backend.entity.DiscoverHeroCardEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;

public interface DiscoverHeroCardRepository extends JpaRepository<DiscoverHeroCardEntity, Long> {

    List<DiscoverHeroCardEntity> findByClientPlatformInAndStatusOrderByUpdatedAtDesc(Collection<String> clientPlatforms, String status);
}
