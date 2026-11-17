import 'package:flutter/material.dart';

/// Brand palette — matches the admin dashboard (calm healthcare teal).
class AppColors {
  AppColors._();

  static const primary = Color(0xFF0D8478);
  static const primaryDark = Color(0xFF0A6A60);
  static const primarySoft = Color(0xFFE3F4F1);

  static const background = Color(0xFFF6F8FA);
  static const surface = Colors.white;
  static const surfaceMuted = Color(0xFFF1F4F7);
  static const border = Color(0xFFE3E8EE);

  static const textPrimary = Color(0xFF0F1B2A);
  static const textSecondary = Color(0xFF5B6B7F);
  static const textMuted = Color(0xFF8A98AA);

  static const success = Color(0xFF15803D);
  static const successSoft = Color(0xFFE6F6EC);
  static const warning = Color(0xFFB45309);
  static const warningSoft = Color(0xFFFDF3E2);
  static const danger = Color(0xFFC2410C);
  static const dangerSoft = Color(0xFFFDECE4);
  static const info = Color(0xFF1D4ED8);
  static const infoSoft = Color(0xFFE7EEFD);

  static const star = Color(0xFFF59E0B);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0D8478), Color(0xFF0B5F57)],
  );
}
