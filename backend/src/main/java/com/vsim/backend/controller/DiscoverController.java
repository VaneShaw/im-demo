package com.vsim.backend.controller;

import com.vsim.backend.auth.AuthService;
import com.vsim.backend.common.ApiResponse;
import com.vsim.backend.service.ImStore;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
public class DiscoverController {

    private final AuthService authService;
    private final ImStore store;

    public DiscoverController(AuthService authService, ImStore store) {
        this.authService = authService;
        this.store = store;
    }

    @GetMapping("/api/v1/discover/modules")
    public ApiResponse<Map<String, Object>> discoverModules(HttpServletRequest request) {
        authService.requireUser(request);
        return ApiResponse.ok(store.listDiscoverModules());
    }

    @GetMapping("/api/v1/discover/hero-card")
    public ApiResponse<Map<String, Object>> discoverHeroCard(HttpServletRequest request) {
        authService.requireUser(request);
        return ApiResponse.ok(store.getDiscoverHeroCard());
    }
}
