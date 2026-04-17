package com.vsim.backend.common;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler(ApiException.class)
    public ResponseEntity<ApiResponse<Object>> handleApiException(ApiException exception) {
        return ResponseEntity
            .status(exception.errorCode().status())
            .body(ApiResponse.error(exception));
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<ApiResponse<Object>> handleException(Exception exception) {
        ApiException apiException = new ApiException(ErrorCode.INTERNAL_ERROR);
        return ResponseEntity
            .status(apiException.errorCode().status())
            .body(ApiResponse.error(apiException));
    }
}
