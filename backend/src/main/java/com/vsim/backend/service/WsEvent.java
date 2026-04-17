package com.vsim.backend.service;

import java.util.Map;

public record WsEvent(String userId, String event, Map<String, Object> data) {
}
