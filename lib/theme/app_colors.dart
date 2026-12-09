import 'package:flutter/material.dart';

/// Palette Creative Studio : bleu nuit profond, beige élégant, blanc cassé,
/// tons crème et doré discret, déclinée en mode clair et mode sombre.
abstract final class AppColors {
  // Mode clair (par défaut)
  static const lightBackground = Color(0xFFFAF6F0); // Crème chaud
  static const lightSurface = Color(0xFFFFFDF9); // Blanc cassé
  static const lightCard = Color(0xFFF3ECE1); // Beige élégant
  static const lightText = Color(0xFF131C31); // Bleu nuit profond
  static const lightSecondaryText = Color(0xFF5A647B); // Bleu ardoise
  static const lightBorder = Color(0xFFE3D9C9); // Bordure champagne

  // Mode sombre travaillé
  static const darkBackground = Color(0xFF0C1220); // Bleu nuit abyssal
  static const darkSurface = Color(0xFF141D30); // Marine profond
  static const darkCard = Color(0xFF1B263E); // Ardoise marine
  static const darkText = Color(0xFFF5EFE6); // Ivoire doux
  static const darkSecondaryText = Color(0xFFA4AFC4); // Gris-bleu clair
  static const darkBorder = Color(0xFF2B3956); // Bordure marine

  // Accents Creative Studio
  static const navy = Color(0xFF1A2744);
  static const gold = Color(0xFFC5963F);
  static const goldLight = Color(0xFFDFB864);
  static const coral = Color(0xFFC45E48); // Terracotta élégant (Rayhan)
  static const coralDark = Color(0xFFE07A62);
  static const lavender = Color(0xFF445CA8); // Indigo royal (Rayen)
  static const lavenderDark = Color(0xFF7B93E8);
  static const teal = Color(0xFF2D8A7B);
  static const tealDark = Color(0xFF4DB8A7);
  static const yellow = gold;

  // Accents fixes par étudiant
  static const rayhanAccent = coral;
  static const rayenAccent = lavender;
  static const accent = gold;

  // Alias conservés pour compatibilité
  static const background = darkBackground;
  static const surface = darkSurface;
  static const card = darkCard;
  static const textPrimary = darkText;
  static const textSecondary = darkSecondaryText;
  static const primaryButton = navy;
  static const secondaryButton = coral;
  static const border = darkBorder;

  static Color accentForStudent(String studentId, {Brightness? brightness}) {
    final isDark = brightness == Brightness.dark;
    switch (studentId) {
      case 'rayhan':
        return isDark ? coralDark : rayhanAccent;
      case 'rayen':
        return isDark ? lavenderDark : rayenAccent;
      default:
        return isDark ? goldLight : gold;
    }
  }
}

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.card,
    required this.textPrimary,
    required this.textSecondary,
    required this.primaryButton,
    required this.secondaryButton,
    required this.border,
    required this.coral,
    required this.lavender,
    required this.teal,
    required this.yellow,
    required this.gold,
    required this.navy,
    required this.onAccent,
  });

  final Color background;
  final Color surface;
  final Color card;
  final Color textPrimary;
  final Color textSecondary;
  final Color primaryButton;
  final Color secondaryButton;
  final Color border;
  final Color coral;
  final Color lavender;
  final Color teal;
  final Color yellow;
  final Color gold;
  final Color navy;
  final Color onAccent;

  static const light = AppPalette(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    card: AppColors.lightCard,
    textPrimary: AppColors.lightText,
    textSecondary: AppColors.lightSecondaryText,
    primaryButton: AppColors.navy,
    secondaryButton: AppColors.coral,
    border: AppColors.lightBorder,
    coral: AppColors.coral,
    lavender: AppColors.lavender,
    teal: AppColors.teal,
    yellow: AppColors.gold,
    gold: AppColors.gold,
    navy: AppColors.navy,
    onAccent: AppColors.lightSurface,
  );

  static const dark = AppPalette(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    card: AppColors.darkCard,
    textPrimary: AppColors.darkText,
    textSecondary: AppColors.darkSecondaryText,
    primaryButton: AppColors.goldLight,
    secondaryButton: AppColors.coralDark,
    border: AppColors.darkBorder,
    coral: AppColors.coralDark,
    lavender: AppColors.lavenderDark,
    teal: AppColors.tealDark,
    yellow: AppColors.goldLight,
    gold: AppColors.goldLight,
    navy: AppColors.navy,
    onAccent: AppColors.darkBackground,
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? card,
    Color? textPrimary,
    Color? textSecondary,
    Color? primaryButton,
    Color? secondaryButton,
    Color? border,
    Color? coral,
    Color? lavender,
    Color? teal,
    Color? yellow,
    Color? gold,
    Color? navy,
    Color? onAccent,
  }) => AppPalette(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    card: card ?? this.card,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    primaryButton: primaryButton ?? this.primaryButton,
    secondaryButton: secondaryButton ?? this.secondaryButton,
    border: border ?? this.border,
    coral: coral ?? this.coral,
    lavender: lavender ?? this.lavender,
    teal: teal ?? this.teal,
    yellow: yellow ?? this.yellow,
    gold: gold ?? this.gold,
    navy: navy ?? this.navy,
    onAccent: onAccent ?? this.onAccent,
  );

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      card: Color.lerp(card, other.card, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      primaryButton: Color.lerp(primaryButton, other.primaryButton, t)!,
      secondaryButton: Color.lerp(secondaryButton, other.secondaryButton, t)!,
      border: Color.lerp(border, other.border, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
      lavender: Color.lerp(lavender, other.lavender, t)!,
      teal: Color.lerp(teal, other.teal, t)!,
      yellow: Color.lerp(yellow, other.yellow, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      navy: Color.lerp(navy, other.navy, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette {
    final theme = Theme.of(this);
    return theme.extension<AppPalette>() ??
        (theme.brightness == Brightness.dark
            ? AppPalette.dark
            : AppPalette.light);
  }

  Color studentAccent(String studentId) {
    return AppColors.accentForStudent(
      studentId,
      brightness: Theme.of(this).brightness,
    );
  }
}
