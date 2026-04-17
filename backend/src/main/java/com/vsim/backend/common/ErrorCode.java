package com.vsim.backend.common;

import org.springframework.http.HttpStatus;

public enum ErrorCode {
    OK(0, HttpStatus.OK, "ok"),
    INVALID_PARAMS(40001, HttpStatus.BAD_REQUEST, "invalid params"),
    PERMISSION_DENIED(40003, HttpStatus.FORBIDDEN, "permission denied"),
    NOT_FOUND(40004, HttpStatus.NOT_FOUND, "resource not found"),
    IDEMPOTENCY_CONFLICT(40009, HttpStatus.CONFLICT, "client_msg_id conflict"),
    RATE_LIMITED(40029, HttpStatus.TOO_MANY_REQUESTS, "too many requests"),
    TOKEN_INVALID(40101, HttpStatus.UNAUTHORIZED, "token invalid"),
    INTERNAL_ERROR(50001, HttpStatus.INTERNAL_SERVER_ERROR, "internal server error"),
    CONFIG_FETCH_FAILED(50003, HttpStatus.INTERNAL_SERVER_ERROR, "config fetch failed");

    private final int code;
    private final HttpStatus status;
    private final String defaultMessage;

    ErrorCode(int code, HttpStatus status, String defaultMessage) {
        this.code = code;
        this.status = status;
        this.defaultMessage = defaultMessage;
    }

    public int code() {
        return code;
    }

    public HttpStatus status() {
        return status;
    }

    public String defaultMessage() {
        return defaultMessage;
    }
}
