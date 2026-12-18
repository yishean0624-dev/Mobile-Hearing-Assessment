import 'package:flutter/material.dart';

@immutable
class ClinicalPalette extends ThemeExtension<ClinicalPalette> {
  final Color standardMode;
  final Color standardModeContainer;
  final Color onStandardModeContainer;
  final Color fsMode;
  final Color fsModeContainer;
  final Color onFsModeContainer;
  final Color simulationBanner;
  final Color onSimulationBanner;
  final LinearGradient brandGradient;

  const ClinicalPalette({
    required this.standardMode,
    required this.standardModeContainer,
    required this.onStandardModeContainer,
    required this.fsMode,
    required this.fsModeContainer,
    required this.onFsModeContainer,
    required this.simulationBanner,
    required this.onSimulationBanner,
    required this.brandGradient,
  });

  // Derived from the logo's Sky Blue (#52AEF7) -> Lavender Violet (#9D6FF3) gradient
  static const light = ClinicalPalette(
    standardMode: Color(
      0xFF1667BD,
    ), // Contrast for white text on active responses.
    standardModeContainer: Color(0xFFE8F3FE),
    onStandardModeContainer: Color(0xFF10498A),
    fsMode: Color(0xFF8856EB), // Pastel Lavender Violet (left side of icon)
    fsModeContainer: Color(0xFFF2ECFE),
    onFsModeContainer: Color(0xFF47218C),
    simulationBanner: Color(0xFFFFF8E6),
    onSimulationBanner: Color(0xFF7A5600),
    brandGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Color(0xFF7445CA), // Deeper lavender for white button text.
        Color(0xFF126EB9),
      ],
    ),
  );

  static const dark = ClinicalPalette(
    standardMode: Color(0xFF8AC4FF),
    standardModeContainer: Color(0xFF133B6B),
    onStandardModeContainer: Color(0xFFE3F1FF),
    fsMode: Color(0xFFC8ADFF),
    fsModeContainer: Color(0xFF3A1E70),
    onFsModeContainer: Color(0xFFF1EAFF),
    simulationBanner: Color(0xFF332808),
    onSimulationBanner: Color(0xFFFFDF85),
    brandGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [Color(0xFF7445CA), Color(0xFF126EB9)],
    ),
  );

  @override
  ClinicalPalette copyWith({
    Color? standardMode,
    Color? standardModeContainer,
    Color? onStandardModeContainer,
    Color? fsMode,
    Color? fsModeContainer,
    Color? onFsModeContainer,
    Color? simulationBanner,
    Color? onSimulationBanner,
    LinearGradient? brandGradient,
  }) {
    return ClinicalPalette(
      standardMode: standardMode ?? this.standardMode,
      standardModeContainer:
          standardModeContainer ?? this.standardModeContainer,
      onStandardModeContainer:
          onStandardModeContainer ?? this.onStandardModeContainer,
      fsMode: fsMode ?? this.fsMode,
      fsModeContainer: fsModeContainer ?? this.fsModeContainer,
      onFsModeContainer: onFsModeContainer ?? this.onFsModeContainer,
      simulationBanner: simulationBanner ?? this.simulationBanner,
      onSimulationBanner: onSimulationBanner ?? this.onSimulationBanner,
      brandGradient: brandGradient ?? this.brandGradient,
    );
  }

  @override
  ClinicalPalette lerp(ThemeExtension<ClinicalPalette>? other, double t) {
    if (other is! ClinicalPalette) return this;
    return ClinicalPalette(
      standardMode: Color.lerp(standardMode, other.standardMode, t)!,
      standardModeContainer: Color.lerp(
        standardModeContainer,
        other.standardModeContainer,
        t,
      )!,
      onStandardModeContainer: Color.lerp(
        onStandardModeContainer,
        other.onStandardModeContainer,
        t,
      )!,
      fsMode: Color.lerp(fsMode, other.fsMode, t)!,
      fsModeContainer: Color.lerp(fsModeContainer, other.fsModeContainer, t)!,
      onFsModeContainer: Color.lerp(
        onFsModeContainer,
        other.onFsModeContainer,
        t,
      )!,
      simulationBanner: Color.lerp(
        simulationBanner,
        other.simulationBanner,
        t,
      )!,
      onSimulationBanner: Color.lerp(
        onSimulationBanner,
        other.onSimulationBanner,
        t,
      )!,
      brandGradient: LinearGradient.lerp(
        brandGradient,
        other.brandGradient,
        t,
      )!,
    );
  }
}

class AppTheme {
  // Primary seed matched to the logo's crisp blue-periwinkle tone
  static const _seedPrimary = Color(0xFF3A8EE6);
  static const _seedSecondary = Color(0xFF8856EB);

  static ThemeData get light {
    final base = ColorScheme.fromSeed(
      seedColor: _seedPrimary,
      secondary: _seedSecondary,
      brightness: Brightness.light,
    );

    final scheme = base.copyWith(
      primary: const Color(0xFF1667BD),
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFE6F2FE),
      onPrimaryContainer: const Color(0xFF0E4482),
      secondary: const Color(0xFF8856EB),
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFF1EBFE),
      onSecondaryContainer: const Color(0xFF431E85),
      // Cool periwinkle-tinted background matching the app icon's soft white base
      surface: const Color(0xFFF5F7FC),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFEEF2FA),
      surfaceContainer: const Color(0xFFE7ECF7),
      surfaceContainerHigh: const Color(0xFFDFE6F4),
      surfaceContainerHighest: const Color(0xFFD6DFF0),
      outlineVariant: const Color(0xFFD3DCF0),
    );

    return _baseTheme(scheme, ClinicalPalette.light).copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: const Color(0xFF52AEF7),
        centerTitle: false,
      ),
    );
  }

  static ThemeData get dark {
    final base = ColorScheme.fromSeed(
      seedColor: _seedPrimary,
      secondary: _seedSecondary,
      brightness: Brightness.dark,
    );

    final scheme = base.copyWith(
      primary: const Color(0xFF74C0FC),
      onPrimary: const Color(0xFF072D59),
      primaryContainer: const Color(0xFF133B6B),
      onPrimaryContainer: const Color(0xFFE3F1FF),
      secondary: const Color(0xFFB892FF),
      onSecondary: const Color(0xFF2E1163),
      secondaryContainer: const Color(0xFF3A1E70),
      onSecondaryContainer: const Color(0xFFF1EAFF),
      surface: const Color(0xFF0F131D),
      surfaceContainerLowest: const Color(0xFF151A27),
      surfaceContainerLow: const Color(0xFF1A2030),
      surfaceContainer: const Color(0xFF20273A),
      surfaceContainerHigh: const Color(0xFF273046),
      surfaceContainerHighest: const Color(0xFF303A54),
    );

    return _baseTheme(scheme, ClinicalPalette.dark).copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLowest,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
    );
  }

  static ThemeData _baseTheme(ColorScheme scheme, ClinicalPalette clinical) {
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      // Keep the accessible names of icon buttons without long-press popups.
      tooltipTheme: const TooltipThemeData(
        triggerMode: TooltipTriggerMode.manual,
      ),
      extensions: [clinical],
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 16,
        shadowColor: Colors.black.withValues(alpha: 0.14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        titleTextStyle: TextStyle(
          fontSize: 18.5,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.25,
          color: scheme.onSurface,
        ),
        contentTextStyle: TextStyle(
          fontSize: 14,
          height: 1.45,
          color: scheme.onSurfaceVariant,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          minimumSize: const Size(0, 48),
          shape: buttonShape,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          side: BorderSide(color: scheme.outlineVariant),
          shape: buttonShape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}
