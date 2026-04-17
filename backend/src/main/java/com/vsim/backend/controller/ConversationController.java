package com.vsim.backend.controller;

import com.vsim.backend.auth.AuthService;
import com.vsim.backend.common.ApiResponse;
import com.vsim.backend.service.ImStore;
import com.vsim.backend.service.MutationResult;
import com.vsim.backend.service.UserProfile;
import com.vsim.backend.websocket.WsGateway;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
public class ConversationController {

    private final AuthService authService;
    private final ImStore store;
    private final WsGateway wsGateway;

    public ConversationController(AuthService authService, ImStore store, WsGateway wsGateway) {
        this.authService = authService;
        this.store = store;
        this.wsGateway = wsGateway;
    }

    @GetMapping("/healthz")
    public ApiResponse<Map<String, Object>> healthz() {
        return ApiResponse.ok(Map.of("status", "ok"));
    }

    @GetMapping("/api/v1/conversations")
    public ApiResponse<Map<String, Object>> listConversations(
        HttpServletRequest request,
        @RequestParam(required = false) String cursor,
        @RequestParam(name = "page_size", required = false) Integer pageSize,
        @RequestParam(required = false) String keyword
    ) {
        UserProfile user = authService.requireUser(request);
        return ApiResponse.ok(store.listConversations(user.userId(), cursor, pageSize, keyword));
    }

    @GetMapping("/api/v1/conversations/unread-summary")
    public ApiResponse<Map<String, Object>> unreadSummary(HttpServletRequest request) {
        UserProfile user = authService.requireUser(request);
        return ApiResponse.ok(store.getUnreadSummary(user.userId()));
    }

    @GetMapping("/api/v1/conversations/{conversationId}")
    public ApiResponse<Map<String, Object>> conversationDetail(
        HttpServletRequest request,
        @PathVariable String conversationId
    ) {
        UserProfile user = authService.requireUser(request);
        return ApiResponse.ok(store.getConversationDetail(user.userId(), conversationId));
    }

    @GetMapping("/api/v1/conversations/{conversationId}/messages")
    public ApiResponse<Map<String, Object>> listMessages(
        HttpServletRequest request,
        @PathVariable String conversationId,
        @RequestParam(required = false) String cursor,
        @RequestParam(name = "page_size", required = false) Integer pageSize
    ) {
        UserProfile user = authService.requireUser(request);
        return ApiResponse.ok(store.listMessages(user.userId(), conversationId, cursor, pageSize));
    }

    @PostMapping("/api/v1/conversations/{conversationId}/read")
    public ApiResponse<Map<String, Object>> markRead(
        HttpServletRequest request,
        @PathVariable String conversationId,
        @RequestBody Map<String, Object> requestBody
    ) {
        UserProfile user = authService.requireUser(request);
        MutationResult result = store.markConversationRead(user.userId(), conversationId, requestBody);
        wsGateway.publish(result.events());
        return ApiResponse.ok(result.data());
    }

    @PostMapping("/api/v1/messages/text")
    public ApiResponse<Map<String, Object>> sendTextMessage(
        HttpServletRequest request,
        @RequestBody Map<String, Object> requestBody
    ) {
        UserProfile user = authService.requireUser(request);
        MutationResult result = store.sendTextMessage(user.userId(), requestBody);
        wsGateway.publish(result.events());
        return ApiResponse.ok(result.data());
    }
}
