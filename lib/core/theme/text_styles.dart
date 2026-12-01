import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

/// All text styles use **Space Grotesk** as the primary typeface
/// (weights 400/500/600/700/800/900), matching the Difwa web design system.
class AppTextStyles {
  AppTextStyles._();

  // ── Display ────────────────────────────────────────────────────────────────
  static TextStyle get displayLg => GoogleFonts.spaceGrotesk(
    fontSize: 36, fontWeight: FontWeight.w800,
    color: AppColors.textPrimary, letterSpacing: -0.5,
  );

  static TextStyle get displayMd => GoogleFonts.spaceGrotesk(
    fontSize: 30, fontWeight: FontWeight.w800,
    color: AppColors.textPrimary, letterSpacing: -0.4,
  );

  // ── Headings ───────────────────────────────────────────────────────────────
  static TextStyle get h1 => GoogleFonts.spaceGrotesk(
    fontSize: 26, fontWeight: FontWeight.w800,
    color: AppColors.textPrimary, letterSpacing: -0.5,
  );

  static TextStyle get h2 => GoogleFonts.spaceGrotesk(
    fontSize: 22, fontWeight: FontWeight.w800,
    color: AppColors.textPrimary, letterSpacing: -0.3,
  );

  static TextStyle get h3 => GoogleFonts.spaceGrotesk(
    fontSize: 18, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary, letterSpacing: -0.2,
  );

  static TextStyle get h4 => GoogleFonts.spaceGrotesk(
    fontSize: 16, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static TextStyle get h5 => GoogleFonts.spaceGrotesk(
    fontSize: 15, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // ── Body ───────────────────────────────────────────────────────────────────
  static TextStyle get bodyLg => GoogleFonts.spaceGrotesk(
    fontSize: 16, fontWeight: FontWeight.w400,
    color: AppColors.textPrimary, height: 1.6,
  );

  static TextStyle get body => GoogleFonts.spaceGrotesk(
    fontSize: 14, fontWeight: FontWeight.w400,
    color: AppColors.textSecondary, height: 1.5,
  );

  static TextStyle get bodySm => GoogleFonts.spaceGrotesk(
    fontSize: 13, fontWeight: FontWeight.w400,
    color: AppColors.textSecondary, height: 1.5,
  );

  // ── Labels ─────────────────────────────────────────────────────────────────
  static TextStyle get labelLg => GoogleFonts.spaceGrotesk(
    fontSize: 14, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get label => GoogleFonts.spaceGrotesk(
    fontSize: 13, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get labelSm => GoogleFonts.spaceGrotesk(
    fontSize: 12, fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );

  // ── Caption / micro ────────────────────────────────────────────────────────
  static TextStyle get caption => GoogleFonts.spaceGrotesk(
    fontSize: 12, fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static TextStyle get micro => GoogleFonts.spaceGrotesk(
    fontSize: 10, fontWeight: FontWeight.w600,
    color: AppColors.textMuted, letterSpacing: 0.4,
  );

  /// ALL-CAPS section labels (e.g. "ORDER SUMMARY", "DELIVERY SLOT").
  static TextStyle get sectionLabel => GoogleFonts.spaceGrotesk(
    fontSize: 10, fontWeight: FontWeight.w700,
    color: AppColors.textSecondary, letterSpacing: 1.0,
  );

  // ── Buttons ────────────────────────────────────────────────────────────────
  static TextStyle get buttonLg => GoogleFonts.spaceGrotesk(
    fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.2,
  );

  static TextStyle get button => GoogleFonts.spaceGrotesk(
    fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.2,
  );

  static TextStyle get buttonSm => GoogleFonts.spaceGrotesk(
    fontSize: 12, fontWeight: FontWeight.w600,
  );

  // ── Numeric / price ────────────────────────────────────────────────────────
  static TextStyle get priceLg => GoogleFonts.spaceGrotesk(
    fontSize: 24, fontWeight: FontWeight.w800,
    color: AppColors.primary,
  );

  static TextStyle get price => GoogleFonts.spaceGrotesk(
    fontSize: 16, fontWeight: FontWeight.w700,
    color: AppColors.primary,
  );

  static TextStyle get priceSm => GoogleFonts.spaceGrotesk(
    fontSize: 13, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  // ── Convenience copies with color overrides ────────────────────────────────
  static TextStyle get bodyPrimary   => body.copyWith(color: AppColors.primary);
  static TextStyle get bodyMuted     => body.copyWith(color: AppColors.textMuted);
  static TextStyle get captionPrimary=> caption.copyWith(color: AppColors.primary);
  static TextStyle get captionMuted  => caption.copyWith(color: AppColors.textMuted);

  // ── Legacy aliases kept for backward compatibility ─────────────────────────
  @Deprecated('Use AppTextStyles.h1') static TextStyle get heading1 => h1;
  @Deprecated('Use AppTextStyles.h2') static TextStyle get heading2 => h2;
  @Deprecated('Use AppTextStyles.h3') static TextStyle get heading3 => h3;
  @Deprecated('Use AppTextStyles.body') static TextStyle get subtitle => bodySm;
  @Deprecated('Use AppTextStyles.button') static TextStyle get buttonText => button;
}
