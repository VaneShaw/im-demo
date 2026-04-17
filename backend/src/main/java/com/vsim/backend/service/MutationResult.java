package com.vsim.backend.service;

import java.util.List;
import java.util.Map;

public record MutationResult(Map<String, Object> data, List<WsEvent> events) {
}
