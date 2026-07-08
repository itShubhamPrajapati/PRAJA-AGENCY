import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_theme.dart';

/// Typography configuration using Google Fonts
class AppTypography {
  // ============================================
  // TEXT STYLES - Using Poppins font family
  // ============================================
  
  // Heading styles - Bold, large text for main titles
  static TextStyle get headingLarge => GoogleFonts.poppins(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );
  
  static TextStyle get headingMedium => GoogleFonts.poppins(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );
  
  static TextStyle get headingSmall => GoogleFonts.poppins(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );
  
  // Subheading styles - Semi-bold for section titles
  static TextStyle get subheadingLarge => GoogleFonts.poppins(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  
  static TextStyle get subheadingMedium => GoogleFonts.poppins(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  
  static TextStyle get subheadingSmall => GoogleFonts.poppins(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  
  // Body styles - Regular weight for content
  static TextStyle get bodyLarge => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    color: Colors.white,
  );
  
  static TextStyle get bodyMedium => GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    color: Colors.white,
  );
  
  static TextStyle get bodySmall => GoogleFonts.poppins(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: Colors.white70,
  );
  
  // Caption styles - Smaller, lighter text for hints
  static TextStyle get captionLarge => GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Colors.white70,
  );
  
  static TextStyle get captionMedium => GoogleFonts.poppins(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: Colors.white70,
  );
  
  static TextStyle get captionSmall => GoogleFonts.poppins(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: Colors.white60,
  );
  
  // Button text styles
  static TextStyle get buttonLarge => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  
  static TextStyle get buttonMedium => GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  
  static TextStyle get buttonSmall => GoogleFonts.poppins(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  
  // Label styles
  static TextStyle get labelLarge => GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Colors.white,
  );
  
  static TextStyle get labelMedium => GoogleFonts.poppins(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: Colors.white,
  );
  
  static TextStyle get labelSmall => GoogleFonts.poppins(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: Colors.white70,
  );
  
  // ============================================
  // ALTERNATE FONTS - Using Inter
  // ============================================
  
  // Inter font for numbers and data display
  static TextStyle get numberLarge => GoogleFonts.inter(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );
  
  static TextStyle get numberMedium => GoogleFonts.inter(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );
  
  static TextStyle get numberSmall => GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  
  // Data/monospace style for prices, codes
  static TextStyle get dataLarge => GoogleFonts.inter(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppTheme.primaryColor,
  );
  
  static TextStyle get dataMedium => GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppTheme.primaryColor,
  );
  
  static TextStyle get dataSmall => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppTheme.primaryColor,
  );
  
  // ============================================
  // THEME TEXT THEME
  // ============================================
  
  /// Get the complete text theme for the app
  static TextTheme get textTheme => TextTheme(
    displayLarge: headingLarge,
    displayMedium: headingMedium,
    displaySmall: headingSmall,
    headlineLarge: subheadingLarge,
    headlineMedium: subheadingMedium,
    headlineSmall: subheadingSmall,
    titleLarge: bodyLarge.copyWith(fontWeight: FontWeight.w600),
    titleMedium: bodyMedium.copyWith(fontWeight: FontWeight.w600),
    titleSmall: bodySmall.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: bodyLarge,
    bodyMedium: bodyMedium,
    bodySmall: bodySmall,
    labelLarge: labelLarge,
    labelMedium: labelMedium,
    labelSmall: labelSmall,
  );
  
  /// Get text theme with custom color
  static TextTheme getTextThemeWithColor(Color color) => TextTheme(
    displayLarge: headingLarge.copyWith(color: color),
    displayMedium: headingMedium.copyWith(color: color),
    displaySmall: headingSmall.copyWith(color: color),
    headlineLarge: subheadingLarge.copyWith(color: color),
    headlineMedium: subheadingMedium.copyWith(color: color),
    headlineSmall: subheadingSmall.copyWith(color: color),
    titleLarge: bodyLarge.copyWith(fontWeight: FontWeight.w600, color: color),
    titleMedium: bodyMedium.copyWith(fontWeight: FontWeight.w600, color: color),
    titleSmall: bodySmall.copyWith(fontWeight: FontWeight.w600, color: color),
    bodyLarge: bodyLarge.copyWith(color: color),
    bodyMedium: bodyMedium.copyWith(color: color),
    bodySmall: bodySmall.copyWith(color: color),
    labelLarge: labelLarge.copyWith(color: color),
    labelMedium: labelMedium.copyWith(color: color),
    labelSmall: labelSmall.copyWith(color: color),
  );
}
