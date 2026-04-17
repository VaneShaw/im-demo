package com.vsim.backend.repository;

import com.vsim.backend.entity.DiscoverModuleEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;

public interface DiscoverModuleRepository extends JpaRepository<DiscoverModuleEntity, Long> {

    List<DiscoverModuleEntity> findByClientPlatformInAndVisibleTrueOrderBySortAsc(Collection<String> clientPlatforms);
}
