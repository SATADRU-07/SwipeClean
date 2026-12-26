import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // Dark appearance — Sleek Architectural Tech
  static const Color background = Color(0xFF0E1014);
  static const Color secondaryBackground = Color(0xFF15181E);
  static const Color cardBackground = Color(0xFF1A1E26);
  static const Color cardElevated = Color(0xFF222732);

  // Restrained warm amber / orange accents (inspired by Hume Smart Home)
  static const Color primaryViolet = Color(0xFFFF8A36); // warm amber primary
  static const Color secondaryPurple = Color(0xFFFF7138); // soft orange
  static const Color pinkAccent = Color(0xFFD8C2A2); // champagne highlight

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB8BBC0);
  static const Color textMuted = Color(0xFF858A91);

  static const Color border = Color(0x24FFFFFF); // crisp 14% hairline
  static const Color borderGlow = Color(0x45FF8A36);

  // Light appearance — Frosted Architectural Glass
  static const Color lightBackground = Color(0xFFEBECEF);
  static const Color lightSurface = Color(0xBFFFFFFF);
  static const Color lightCard = Color(0xCCFFFFFF);
  static const Color lightPrimary = Color(0xFFE86F1F);
  static const Color lightAccent = Color(0xFFB99A72);
  static const Color lightTextPrimary = Color(0xFF1B1E23);
  static const Color lightTextSecondary = Color(0xFF5F656E);
  static const Color lightBorder = Color(0x1F000000);

  // Semantic colours
  static const Color success = Color(0xFF4CAF7D); // subtle green
  static const Color delete = Color(0xFFE05A5A); // controlled coral/red
  static const Color warning = Color(0xFFFF8A36); // warm amber
  static const Color info = Color(0xFFB8BBC0); // soft neutral grey

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2A2D32), Color(0xFF1B1D21)],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFF7138), Color(0xFFFF8A36)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E232C), Color(0xFF15181E)],
  );

  static const RadialGradient backgroundGlow = RadialGradient(
    center: Alignment(0.25, -0.5),
    radius: 1.2,
    colors: [Color(0x16FF8A36), Color(0x000E1014)],
  );
}
