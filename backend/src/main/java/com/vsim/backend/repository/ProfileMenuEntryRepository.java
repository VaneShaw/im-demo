package com.vsim.backend.repository;

import com.vsim.backend.entity.ProfileMenuEntryEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;

public interface ProfileMenuEntryRepository extends JpaRepository<ProfileMenuEntryEntity, Long> {

    List<ProfileMenuEntryEntity> findByClientPlatformInAndVisibleTrueOrderBySortAsc(Collection<String> clientPlatforms);
}
