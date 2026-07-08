import 'package:flutter/material.dart';

/// Comprehensive Design System for Ticket Manager Pro
/// Implements a cohesive visual design system with accessibility in mind
class AppDesignSystem {
  // ============================================
  // COLOR PALETTE
  // ============================================
  
  // Primary Colors - Purple (#6C5CE7)
  static const Color primary = Color(0xFF6C5CE7);
  static const Color primaryLight = Color(0xFF8B7CF7);
  static const Color primaryDark = Color(0xFF5A4BD4);
  static const Color primarySurface = Color(0xFF2A2740);
  
  // Secondary Colors - Purple/Pink
  static const Color secondary = Color(0xFF8B5CF6);
  static const Color secondaryLight = Color(0xFFA78BFA);
  static const Color secondaryDark = Color(0xFF7C3AED);
  
  // Accent Colors
  static const Color accent = Color(0xFF10B981);
  static const Color accentLight = Color(0xFF34D399);
  static const Color accentDark = Color(0xFF059669);
  
  // Semantic Colors
  static const Color success = Color(0xFF00B894);
  static const Color successLight = Color(0xFFD4F8E8);
  static const Color successDark = Color(0xFF00A185);
  
  static const Color warning = Color(0xFFFF9500);
  static const Color warningLight = Color(0xFFFFE8CC);
  static const Color warningDark = Color(0xFFE68600);
  
  static const Color error = Color(0xFFFF3B30);
  static const Color errorLight = Color(0xFFFFD9D9);
  static const Color errorDark = Color(0xFFE62E25);
  
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDBEAFE);
  static const Color infoDark = Color(0xFF2563EB);
  
  // Profit/Loss Colors
  static const Color profit = Color(0xFF8B5CF6);
  static const Color profitLight = Color(0xFFEDE9FE);
  static const Color loss = Color(0xFFEF4444);
  static const Color lossLight = Color(0xFFFEE2E2);
  
  // Neutral Colors - Dark Theme (OLED style as per requirements)
  static const Color darkBackground = Color(0xFF0D0D12);
  static const Color darkSurface = Color(0xFF1A1A24);
  static const Color darkSurfaceElevated = Color(0xFF222230);
  static const Color darkCard = Color(0xFF1A1A24);
  static const Color darkBorder = Color(0xFF2A2A35);
  static const Color darkDivider = Color(0xFF252532);
  
  // Neutral Colors - Light Theme
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF1F5F9);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightDivider = Color(0xFFCBD5E1);
  
  // Text Colors - Dark Theme
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextTertiary = Color(0xFF64748B);
  static const Color darkTextDisabled = Color(0xFF475569);
  
  // Text Colors - Light Theme
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextTertiary = Color(0xFF64748B);
  static const Color lightTextDisabled = Color(0xFF94A3B8);
  
  // Status Badge Colors
  static const Color statusBooked = Color(0xFF3B82F6);
  static const Color statusPending = Color(0xFFF59E0B);
  static const Color statusCompleted = Color(0xFF10B981);
  static const Color statusCancelled = Color(0xFFEF4444);
  static const Color statusPartial = Color(0xFF8B5CF6);
  
  // ============================================
  // GRADIENTS
  // ============================================
  
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient primaryGradientLight = LinearGradient(
    colors: [primaryLight, secondaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient successGradient = LinearGradient(
    colors: [success, Color(0xFF34D399)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient warningGradient = LinearGradient(
    colors: [warning, Color(0xFFFBBF24)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient errorGradient = LinearGradient(
    colors: [error, Color(0xFFF87171)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient profitGradient = LinearGradient(
    colors: [profit, Color(0xFFA78BFA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient darkSurfaceGradient = LinearGradient(
    colors: [darkSurface, darkSurfaceElevated],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  // ============================================
  // BORDER RADIUS
  // ============================================
  
  static const double radiusNone = 0.0;
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 20.0;
  static const double radiusXXLarge = 24.0;
  static const double radiusFull = 999.0;
  
  static BorderRadius get borderRadiusNone => BorderRadius.circular(radiusNone);
  static BorderRadius get borderRadiusSmall => BorderRadius.circular(radiusSmall);
  static BorderRadius get borderRadiusMedium => BorderRadius.circular(radiusMedium);
  static BorderRadius get borderRadiusLarge => BorderRadius.circular(radiusLarge);
  static BorderRadius get borderRadiusXLarge => BorderRadius.circular(radiusXLarge);
  static BorderRadius get borderRadiusXXLarge => BorderRadius.circular(radiusXXLarge);
  static BorderRadius get borderRadiusFull => BorderRadius.circular(radiusFull);
  
  // ============================================
  // SPACING
  // ============================================
  
  static const double spacingNone = 0.0;
  static const double spacingXSmall = 4.0;
  static const double spacingSmall = 8.0;
  static const double spacingMedium = 12.0;
  static const double spacingLarge = 16.0;
  static const double spacingXLarge = 20.0;
  static const double spacingXXLarge = 24.0;
  static const double spacing3XLarge = 32.0;
  static const double spacing4XLarge = 40.0;
  static const double spacing5XLarge = 48.0;
  
  // Padding shortcuts
  static EdgeInsets get paddingNone => const EdgeInsets.all(spacingNone);
  static EdgeInsets get paddingXSmall => const EdgeInsets.all(spacingXSmall);
  static EdgeInsets get paddingSmall => const EdgeInsets.all(spacingSmall);
  static EdgeInsets get paddingMedium => const EdgeInsets.all(spacingMedium);
  static EdgeInsets get paddingLarge => const EdgeInsets.all(spacingLarge);
  static EdgeInsets get paddingXLarge => const EdgeInsets.all(spacingXLarge);
  static EdgeInsets get paddingXXLarge => const EdgeInsets.all(spacingXXLarge);
  static EdgeInsets get padding3XLarge => const EdgeInsets.all(spacing3XLarge);
  
  static EdgeInsets get horizontalPaddingNone => const EdgeInsets.symmetric(horizontal: spacingNone);
  static EdgeInsets get horizontalPaddingXSmall => const EdgeInsets.symmetric(horizontal: spacingXSmall);
  static EdgeInsets get horizontalPaddingSmall => const EdgeInsets.symmetric(horizontal: spacingSmall);
  static EdgeInsets get horizontalPaddingMedium => const EdgeInsets.symmetric(horizontal: spacingMedium);
  static EdgeInsets get horizontalPaddingLarge => const EdgeInsets.symmetric(horizontal: spacingLarge);
  static EdgeInsets get horizontalPaddingXLarge => const EdgeInsets.symmetric(horizontal: spacingXLarge);
  static EdgeInsets get horizontalPaddingXXLarge => const EdgeInsets.symmetric(horizontal: spacingXXLarge);
  
  static EdgeInsets get verticalPaddingNone => const EdgeInsets.symmetric(vertical: spacingNone);
  static EdgeInsets get verticalPaddingXSmall => const EdgeInsets.symmetric(vertical: spacingXSmall);
  static EdgeInsets get verticalPaddingSmall => const EdgeInsets.symmetric(vertical: spacingSmall);
  static EdgeInsets get verticalPaddingMedium => const EdgeInsets.symmetric(vertical: spacingMedium);
  static EdgeInsets get verticalPaddingLarge => const EdgeInsets.symmetric(vertical: spacingLarge);
  static EdgeInsets get verticalPaddingXLarge => const EdgeInsets.symmetric(vertical: spacingXLarge);
  static EdgeInsets get verticalPaddingXXLarge => const EdgeInsets.symmetric(vertical: spacingXXLarge);
  
  // Screen padding
  static EdgeInsets get screenPadding => const EdgeInsets.all(spacingLarge);
  static EdgeInsets get screenPaddingHorizontal => const EdgeInsets.symmetric(horizontal: spacingLarge);
  static EdgeInsets get screenPaddingVertical => const EdgeInsets.symmetric(vertical: spacingLarge);
  
  // Card padding
  static EdgeInsets get cardPadding => const EdgeInsets.all(spacingLarge);
  static EdgeInsets get cardPaddingCompact => const EdgeInsets.all(spacingMedium);
  
  // ============================================
  // ELEVATION / SHADOWS
  // ============================================
  
  static List<BoxShadow> get shadowNone => [];
  
  static List<BoxShadow> get shadowSmall => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.05),
      blurRadius: 4,
      offset: const Offset(0, 2),
    ),
  ];
  
  static List<BoxShadow> get shadowMedium => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.08),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
  ];
  
  static List<BoxShadow> get shadowLarge => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.12),
      blurRadius: 16,
      offset: const Offset(0, 8),
    ),
  ];
  
  static List<BoxShadow> get shadowXLarge => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.16),
      blurRadius: 24,
      offset: const Offset(0, 12),
    ),
  ];
  
  static List<BoxShadow> get shadowGlow => [
    BoxShadow(
      color: primary.withValues(alpha: 0.3),
      blurRadius: 20,
      spreadRadius: 2,
    ),
  ];
  
  // ============================================
  // ANIMATION
  // ============================================
  
  static const Duration animationDurationInstant = Duration(milliseconds: 100);
  static const Duration animationDurationFast = Duration(milliseconds: 200);
  static const Duration animationDurationNormal = Duration(milliseconds: 300);
  static const Duration animationDurationSlow = Duration(milliseconds: 500);
  static const Duration animationDurationVerySlow = Duration(milliseconds: 800);
  
  static const Curve animationCurveDefault = Curves.easeInOut;
  static const Curve animationCurveEnter = Curves.easeOut;
  static const Curve animationCurveExit = Curves.easeIn;
  static const Curve animationCurveBounce = Curves.elasticOut;
  static const Curve animationCurveSharp = Curves.easeOutCubic;
  
  // ============================================
  // ICON SIZES
  // ============================================
  
  static const double iconSizeXSmall = 12.0;
  static const double iconSizeSmall = 16.0;
  static const double iconSizeMedium = 20.0;
  static const double iconSizeLarge = 24.0;
  static const double iconSizeXLarge = 32.0;
  static const double iconSizeXXLarge = 48.0;
  static const double iconSize3XLarge = 64.0;
  
  // ============================================
  // COMPONENT SIZES
  // ============================================
  
  static const double buttonHeightSmall = 32.0;
  static const double buttonHeightMedium = 40.0;
  static const double buttonHeightLarge = 48.0;
  static const double buttonHeightXLarge = 56.0;
  
  static const double inputHeightSmall = 36.0;
  static const double inputHeightMedium = 44.0;
  static const double inputHeightLarge = 52.0;
  
  static const double navBarHeight = 64.0;
  static const double appBarHeight = 56.0;
  static const double tabBarHeight = 48.0;
  static const double toolbarHeight = 48.0;
  
  static const double avatarSizeSmall = 32.0;
  static const double avatarSizeMedium = 40.0;
  static const double avatarSizeLarge = 56.0;
  static const double avatarSizeXLarge = 80.0;
  
  static const double dividerThickness = 1.0;
  static const double borderWidthThin = 1.0;
  static const double borderWidthMedium = 2.0;
  static const double borderWidthThick = 3.0;
  
  // ============================================
  // RESPONSIVE BREAKPOINTS
  // ============================================
  
  static const double breakpointMobile = 320.0;
  static const double breakpointTablet = 768.0;
  static const double breakpointDesktop = 1024.0;
  static const double breakpointWide = 1440.0;
  
  /// Check if current screen is mobile
  static bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < breakpointTablet;
  }
  
  /// Check if current screen is tablet
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= breakpointTablet && width < breakpointDesktop;
  }
  
  /// Check if current screen is desktop
  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= breakpointDesktop;
  }
  
  /// Get responsive value based on screen width
  static T responsive<T>(BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    final width = MediaQuery.of(context).size.width;
    if (width >= breakpointDesktop && desktop != null) {
      return desktop;
    } else if (width >= breakpointTablet && tablet != null) {
      return tablet;
    }
    return mobile;
  }
  
  // ============================================
  // DARK THEME
  // ============================================
  
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primary,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        primaryContainer: primaryDark,
        secondary: secondary,
        secondaryContainer: secondaryDark,
        surface: darkSurface,
        error: error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: darkTextPrimary,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: darkTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: darkTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadiusLarge,
          side: const BorderSide(color: darkBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurfaceElevated,
        border: OutlineInputBorder(
          borderRadius: borderRadiusMedium,
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: borderRadiusMedium,
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadiusMedium,
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: borderRadiusMedium,
          borderSide: const BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: borderRadiusMedium,
          borderSide: const BorderSide(color: error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: const TextStyle(color: darkTextSecondary),
        hintStyle: const TextStyle(color: darkTextTertiary),
        errorStyle: const TextStyle(color: error),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: borderRadiusMedium,
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: borderRadiusMedium,
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: CircleBorder(),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
        selectedItemColor: primary,
        unselectedItemColor: darkTextTertiary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkSurface,
        indicatorColor: primary.withValues(alpha: 0.2),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: darkTextTertiary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primary, size: 24);
          }
          return const IconThemeData(color: darkTextTertiary, size: 24);
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: darkDivider,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkSurfaceElevated,
        selectedColor: primary.withValues(alpha: 0.2),
        disabledColor: darkSurfaceElevated,
        labelStyle: const TextStyle(color: darkTextPrimary, fontSize: 13),
        secondaryLabelStyle: const TextStyle(color: darkTextSecondary, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: borderRadiusSmall,
          side: const BorderSide(color: darkBorder),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadiusXLarge,
          side: const BorderSide(color: darkBorder),
        ),
        titleTextStyle: const TextStyle(
          color: darkTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: const TextStyle(
          color: darkTextSecondary,
          fontSize: 14,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: darkCard,
        contentTextStyle: const TextStyle(color: darkTextPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadiusMedium,
        ),
        actionTextColor: primary,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: darkBorder,
        circularTrackColor: darkBorder,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: darkBorder,
        thumbColor: primary,
        overlayColor: primary.withValues(alpha: 0.2),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return darkTextTertiary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary.withValues(alpha: 0.5);
          return darkBorder;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: borderRadiusSmall,
        ),
        side: const BorderSide(color: darkBorder, width: 2),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return darkTextTertiary;
        }),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: darkTextTertiary,
        indicatorColor: primary,
        dividerColor: darkBorder,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: darkCard,
          borderRadius: borderRadiusSmall,
          border: Border.all(color: darkBorder),
        ),
        textStyle: const TextStyle(color: darkTextPrimary, fontSize: 12),
      ),
    );
  }
  
  // ============================================
  // LIGHT THEME
  // ============================================
  
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primary,
      scaffoldBackgroundColor: lightBackground,
      colorScheme: const ColorScheme.light(
        primary: primary,
        primaryContainer: primarySurface,
        secondary: secondary,
        secondaryContainer: Color(0xFFF3E8FF),
        surface: lightSurface,
        error: error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: lightTextPrimary,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: lightSurface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: lightTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: lightTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadiusLarge,
          side: const BorderSide(color: lightBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightSurfaceElevated,
        border: OutlineInputBorder(
          borderRadius: borderRadiusMedium,
          borderSide: const BorderSide(color: lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: borderRadiusMedium,
          borderSide: const BorderSide(color: lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadiusMedium,
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: borderRadiusMedium,
          borderSide: const BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: borderRadiusMedium,
          borderSide: const BorderSide(color: error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: const TextStyle(color: lightTextSecondary),
        hintStyle: const TextStyle(color: lightTextTertiary),
        errorStyle: const TextStyle(color: error),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: borderRadiusMedium,
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: borderRadiusMedium,
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: CircleBorder(),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: lightSurface,
        selectedItemColor: primary,
        unselectedItemColor: lightTextTertiary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: lightSurface,
        indicatorColor: primary.withValues(alpha: 0.15),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: lightTextTertiary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primary, size: 24);
          }
          return const IconThemeData(color: lightTextTertiary, size: 24);
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: lightDivider,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: lightSurfaceElevated,
        selectedColor: primary.withValues(alpha: 0.15),
        disabledColor: lightSurfaceElevated,
        labelStyle: const TextStyle(color: lightTextPrimary, fontSize: 13),
        secondaryLabelStyle: const TextStyle(color: lightTextSecondary, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: borderRadiusSmall,
          side: const BorderSide(color: lightBorder),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadiusXLarge,
          side: const BorderSide(color: lightBorder),
        ),
        titleTextStyle: const TextStyle(
          color: lightTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: const TextStyle(
          color: lightTextSecondary,
          fontSize: 14,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: lightTextPrimary,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadiusMedium,
        ),
        actionTextColor: primaryLight,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: lightBorder,
        circularTrackColor: lightBorder,
      ),
    );
  }
}

/// Extension for easy access to design system in BuildContext
extension DesignSystemContext on BuildContext {
  AppDesignSystem get design => AppDesignSystem();
  
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  
  bool get isMobile => MediaQuery.of(this).size.width < AppDesignSystem.breakpointTablet;
  bool get isTablet => MediaQuery.of(this).size.width >= AppDesignSystem.breakpointTablet && 
                        MediaQuery.of(this).size.width < AppDesignSystem.breakpointDesktop;
  bool get isDesktop => MediaQuery.of(this).size.width >= AppDesignSystem.breakpointDesktop;
}
