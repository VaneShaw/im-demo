package com.vsim.backend.service;

public record UserProfile(
    String userId,
    String displayName,
    String wechatId,
    String avatarUrl,
    String avatarText,
    String qrCodeUrl
) {
}
