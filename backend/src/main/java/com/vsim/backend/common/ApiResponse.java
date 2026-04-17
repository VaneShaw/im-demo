package com.vsim.backend.common;

public record ApiResponse<T>(int code, String message, T data) {

    public static <T> ApiResponse<T> ok(T data) {
        return new ApiResponse<>(ErrorCode.OK.code(), ErrorCode.OK.defaultMessage(), data);
    }

    public static ApiResponse<Object> error(ApiException exception) {
        return new ApiResponse<>(
            exception.errorCode().code(),
            exception.getMessage(),
            exception.data()
        );
    }
}
