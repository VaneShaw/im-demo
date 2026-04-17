package com.vsim.backend.websocket;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.vsim.backend.service.ImStore;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import java.util.Map;

@Component
public class ImTextWebSocketHandler extends TextWebSocketHandler {

    private static final TypeReference<Map<String, Object>> MAP_TYPE = new TypeReference<>() {
    };

    private final ImStore store;
    private final WsGateway wsGateway;
    private final ObjectMapper objectMapper;

    public ImTextWebSocketHandler(ImStore store, WsGateway wsGateway, ObjectMapper objectMapper) {
        this.store = store;
        this.wsGateway = wsGateway;
        this.objectMapper = objectMapper;
    }

    @Override
    public void afterConnectionEstablished(WebSocketSession session) {
        String userId = getUserId(session);
        if (userId == null) {
            return;
        }

        wsGateway.register(userId, session);
        wsGateway.publish(store.updatePresence(userId, "online"));
    }

    @Override
    protected void handleTextMessage(WebSocketSession session, TextMessage message) {
        String userId = getUserId(session);
        if (userId == null) {
            return;
        }

        try {
            Map<String, Object> payload = objectMapper.readValue(message.getPayload(), MAP_TYPE);
            if ("ping".equals(String.valueOf(payload.get("event")))) {
                wsGateway.sendToUser(userId, "pong", Map.of());
            }
        } catch (Exception ignored) {
        }
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
        handleDisconnect(session);
    }

    @Override
    public void handleTransportError(WebSocketSession session, Throwable exception) throws Exception {
        handleDisconnect(session);
        if (session.isOpen()) {
            session.close();
        }
    }

    private void handleDisconnect(WebSocketSession session) {
        String userId = getUserId(session);
        if (userId == null) {
            return;
        }

        boolean noActiveSession = wsGateway.unregister(userId, session);
        if (noActiveSession) {
            wsGateway.publish(store.updatePresence(userId, "offline"));
        }
    }

    private String getUserId(WebSocketSession session) {
        Object value = session.getAttributes().get("userId");
        return value == null ? null : String.valueOf(value);
    }
}
