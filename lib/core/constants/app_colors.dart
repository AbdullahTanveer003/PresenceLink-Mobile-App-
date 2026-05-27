import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary Gradient Brand Colors
  static const Color primary = Color(0xFF6366F1); // Indigo
  static const Color secondary = Color(0xFF10B981); // Emerald
  static const Color accent = Color(0xFF8B5CF6); // Violet

  // Dark Theme Colors
  static const Color darkBg = Color(0xFF0B0F19); // Midnight Black
  static const Color darkCard = Color(0xFF1E293B); // Slate Gray Card
  static const Color darkSurface = Color(0xFF0F172A); // Slate Blue Container
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // Light Theme Colors
  static const Color lightBg = Color(0xFFF8FAFC); // Clean Slate
  static const Color lightCard = Colors.white;
  static const Color lightSurface = Color(0xFFF1F5F9);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);

  // Presence Status Indicators
  static const Color online = Color(0xFF10B981); // Emerald Green
  static const Color offline = Color(0xFF64748B); // Cool Slate
  static const Color idle = Color(0xFFF59E0B); // Amber
  static const Color sleeping = Color(0xFF3B82F6); // Cyber Blue
  static const Color lowBattery = Color(0xFFEF4444); // Neon Red
  static const Color charging = Color(0xFF06B6D4); // Cyber Cyan

  // Gradients
  static const Gradient brandGradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient activeGradient = LinearGradient(
    colors: [Color(0xFF00F2FE), Color(0xFF4FACFE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient criticalGradient = LinearGradient(
    colors: [Color(0xFFF857A6), Color(0xFFFF5858)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
