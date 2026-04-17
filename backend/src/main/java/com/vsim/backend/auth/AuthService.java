package com.vsim.backend.auth;

import com.vsim.backend.common.ApiException;
import com.vsim.backend.common.ErrorCode;
import com.vsim.backend.service.ImStore;
import com.vsim.backend.service.UserProfile;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.stereotype.Service;

@Service
public class AuthService {

    private final ImStore store;

    public AuthService(ImStore store) {
        this.store = store;
    }

    public UserProfile requireUser(HttpServletRequest request) {
        String authorization = request.getHeader("Authorization");
        if (authorization == null || !authorization.startsWith("Bearer ")) {
            throw new ApiException(ErrorCode.TOKEN_INVALID);
        }

        return requireUserByToken(authorization.substring("Bearer ".length()).trim());
    }

    public UserProfile requireUserByToken(String token) {
        return store.findUserByToken(token)
            .orElseThrow(() -> new ApiException(ErrorCode.TOKEN_INVALID));
    }
}
