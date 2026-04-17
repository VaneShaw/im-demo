package com.vsim.backend.repository;

import com.vsim.backend.entity.ContactRelationEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ContactRelationRepository extends JpaRepository<ContactRelationEntity, Long> {

    List<ContactRelationEntity> findByOwnerUserIdAndRelationStatus(String ownerUserId, String relationStatus);

    List<ContactRelationEntity> findByContactUserIdAndRelationStatus(String contactUserId, String relationStatus);
}
