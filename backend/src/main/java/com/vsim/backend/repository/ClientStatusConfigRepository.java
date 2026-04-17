package com.vsim.backend.repository;

import com.vsim.backend.entity.ClientStatusConfigEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface ClientStatusConfigRepository extends JpaRepository<ClientStatusConfigEntity, Long> {

    Optional<ClientStatusConfigEntity> findByClientPlatform(String clientPlatform);
}
