import 'package:flutter/material.dart';

class AppColors {
  // ── Primaires SaamayaOcity ────────────────────────────────────
  static const Color primary       = Color(0xFF0A1628); // Bleu nuit
  static const Color secondary     = Color(0xFFF97316); // Orange
  static const Color accentLight   = Color(0xFFFEF3E9); // Orange léger

  // Alias pour compatibilité avec les anciens écrans
  static const Color bgLight   = Color(0xFFF5F7FA);
  static const Color bgDark    = Color(0xFF0A1628);
  static const Color textDark  = Color(0xFF0A1628);
  static const Color textLight = Colors.white;
  static const Color textGrey  = Color(0xFF6B7280);

  // ── États ────────────────────────────────────────────────────
  static const Color success   = Color(0xFF22C55E);
  static const Color warning   = Color(0xFFF59E0B);
  static const Color error     = Color(0xFFEF4444);
  static const Color info      = Color(0xFF3B82F6);

  // ── Neutres ──────────────────────────────────────────────────
  static const Color gray50    = Color(0xFFF9FAFB);
  static const Color gray100   = Color(0xFFF3F4F6);
  static const Color gray200   = Color(0xFFE5E7EB);
  static const Color gray400   = Color(0xFF9CA3AF);
  static const Color gray600   = Color(0xFF4B5563);
  static const Color gray900   = Color(0xFF111827);

  // ── Carte / trafic ───────────────────────────────────────────
  static const Color routeGreen  = Color(0xFF22C55E);
  static const Color routeOrange = Color(0xFFF59E0B);
  static const Color routeRed    = Color(0xFFEF4444);

  // ── Classes de service ───────────────────────────────────────
  static const Color classEco         = Color(0xFF6B7280);
  static const Color classConfort     = Color(0xFF3B82F6);
  static const Color classConfortPlus = Color(0xFF8B5CF6);

  // ── Gradients ────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0A1628), Color(0xFF1E3A5F)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFF97316), Color(0xFFEA580C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
