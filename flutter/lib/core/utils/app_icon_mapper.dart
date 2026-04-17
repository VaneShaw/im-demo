import 'package:flutter/material.dart';

class AppIconMapper {
  const AppIconMapper._();

  static IconData resolve(String key) {
    return switch (key) {
      'person_add' => Icons.person_add_alt_1_rounded,
      'group' => Icons.groups_rounded,
      'label' => Icons.label_rounded,
      'verified' => Icons.verified_rounded,
      'camera' => Icons.camera_alt_rounded,
      'search' => Icons.search_rounded,
      'qr_code_scanner' => Icons.qr_code_scanner_rounded,
      'vibration' => Icons.vibration_rounded,
      'newspaper' => Icons.newspaper_rounded,
      'near_me' => Icons.near_me_rounded,
      'live_tv' => Icons.live_tv_rounded,
      'widgets' => Icons.widgets_rounded,
      'payments' => Icons.payments_rounded,
      'favorite' => Icons.favorite_rounded,
      'photo_library' => Icons.photo_library_rounded,
      'credit_card' => Icons.credit_card_rounded,
      'sentiment_satisfied' => Icons.sentiment_satisfied_rounded,
      'settings' => Icons.settings_rounded,
      _ => Icons.radio_button_unchecked_rounded,
    };
  }
}
