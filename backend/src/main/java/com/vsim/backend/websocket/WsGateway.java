package com.vsim.backend.websocket;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.vsim.backend.common.JsonMaps;
import com.vsim.backend.service.WsEvent;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;

import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;

@Component
public class WsGateway {

    private final ObjectMapper objectMapper;
    private final AtomicLong traceSequence = new AtomicLong();
    private final Map<String, Set<WebSocketSession>> sessionsByUserId = new ConcurrentHashMap<>();

    public WsGateway(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
    }

    public void register(String userId, WebSocketSession session) {
        sessionsByUserId.computeIfAbsent(userId, ignored -> ConcurrentHashMap.newKeySet()).add(session);
    }

    public boolean unregister(String userId, WebSocketSession session) {
        Set<WebSocketSession> sessions = sessionsByUserId.get(userId);
        if (sessions == null) {
            return true;
        }
        sessions.remove(session);
        if (sessions.isEmpty()) {
            sessionsByUserId.remove(userId);
            return true;
        }
        return false;
    }

    public void publish(List<WsEvent> events) {
        for (WsEvent event : events) {
            sendToUser(event.userId(), event.event(), event.data());
        }
    }

    public void sendToUser(String userId, String event, Map<String, Object> data) {
        Set<WebSocketSession> sessions = sessionsByUserId.get(userId);
        if (sessions == null || sessions.isEmpty()) {
            return;
        }

        String payload = serialize(JsonMaps.of(
            "event", event,
            "trace_id", nextTraceId(),
            "ts", java.time.OffsetDateTime.now(java.time.ZoneOffset.ofHours(8)).format(java.time.format.DateTimeFormatter.ISO_OFFSET_DATE_TIME),
            "data", data
        ));

        for (WebSocketSession session : sessions) {
            if (!session.isOpen()) {
                continue;
            }
            try {
                session.sendMessage(new TextMessage(payload));
            } catch (Exception ignored) {
            }
        }
    }

    private String nextTraceId() {
        return "trace_ws_" + String.format("%06d", traceSequence.incrementAndGet());
    }

    private String serialize(Map<String, Object> payload) {
        try {
            return objectMapper.writeValueAsString(payload);
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Failed to serialize websocket payload", exception);
        }
    }
}
