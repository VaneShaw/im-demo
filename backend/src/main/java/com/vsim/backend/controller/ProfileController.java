package com.vsim.backend.controller;

import com.vsim.backend.auth.AuthService;
import com.vsim.backend.common.ApiResponse;
import com.vsim.backend.service.ImStore;
import com.vsim.backend.service.UserProfile;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
public class ProfileController {

    private final AuthService authService;
    private final ImStore store;

    public ProfileController(AuthService authService, ImStore store) {
        this.authService = authService;
        this.store = store;
    }

    @GetMapping("/api/v1/me/profile")
    public ApiResponse<Map<String, Object>> myProfile(HttpServletRequest request) {
        UserProfile user = authService.requireUser(request);
        return ApiResponse.ok(store.getMyProfile(user.userId()));
    }

    @GetMapping("/api/v1/me/menu")
    public ApiResponse<Map<String, Object>> myMenu(HttpServletRequest request) {
        authService.requireUser(request);
        return ApiResponse.ok(store.getMyMenu());
    }

    @GetMapping("/api/v1/me/client-status")
    public ApiResponse<Map<String, Object>> myClientStatus(HttpServletRequest request) {
        authService.requireUser(request);
        return ApiResponse.ok(store.getMyClientStatus());
    }
}
