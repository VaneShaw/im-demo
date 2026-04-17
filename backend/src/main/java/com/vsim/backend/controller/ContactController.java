package com.vsim.backend.controller;

import com.vsim.backend.auth.AuthService;
import com.vsim.backend.common.ApiResponse;
import com.vsim.backend.service.ImStore;
import com.vsim.backend.service.UserProfile;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
public class ContactController {

    private final AuthService authService;
    private final ImStore store;

    public ContactController(AuthService authService, ImStore store) {
        this.authService = authService;
        this.store = store;
    }

    @GetMapping("/api/v1/contacts")
    public ApiResponse<Map<String, Object>> listContacts(
        HttpServletRequest request,
        @RequestParam(required = false) String keyword
    ) {
        UserProfile user = authService.requireUser(request);
        return ApiResponse.ok(store.listContacts(user.userId(), keyword));
    }

    @GetMapping("/api/v1/contacts/search")
    public ApiResponse<Map<String, Object>> searchContacts(
        HttpServletRequest request,
        @RequestParam(required = false) String keyword
    ) {
        UserProfile user = authService.requireUser(request);
        return ApiResponse.ok(store.searchContacts(user.userId(), keyword));
    }
}
