import 'package:flutter/material.dart';

/// Centralized color palette extracted from the icon + comfortable neutrals.
abstract final class AppColors {
  // Brand tones from `assets/icon/app_icon.png`.
  static const Color blue500 = Color(0xFF2E81FF);
  static const Color blue600 = Color(0xFF1F6FEF);
  static const Color amber500 = Color(0xFFF8C600);
  static const Color amber600 = Color(0xFFE8B700);

  // Comfortable UI neutrals.
  static const Color backgroundTop = Color(0xFFF8FBFF);
  static const Color backgroundBottom = Color(0xFFFAFAF2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFEFF3F7);
  static const Color border = Color(0xFFD5DCE7);
  static const Color shadowSoft = Color(0x22000000);

  static const Color textPrimary = Color(0xFF101828);
  static const Color textSecondary = Color(0xFF475467);
  static const Color success = Color(0xFF00BFA5);
}
