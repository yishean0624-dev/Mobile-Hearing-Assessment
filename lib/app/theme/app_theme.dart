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

  const ClinicalPalette({
    required this.standardMode,
    required this.standardModeContainer,
    required this.onStandardModeContainer,
    required this.fsMode,
    required this.fsModeContainer,
    required this.onFsModeContainer,
    required this.simulationBanner,
    required this.onSimulationBanner,
  });

  static const light = ClinicalPalette(
    standardMode: Color(0xFF1565C0), // Clinical Blue
    standardModeContainer: Color(0xFFE3F2FD),
    onStandardModeContainer: Color(0xFF0D47A1),
    fsMode: Color(0xFF6A1B9A), // FS Purple
    fsModeContainer: Color(0xFFF3E5F5),
    onFsModeContainer: Color(0xFF4A148C),
    simulationBanner: Color(0xFFFFF8E1), // Amber Warning Surface
    onSimulationBanner: Color(0xFF795500),
  );

  static const dark = ClinicalPalette(
    standardMode: Color(0xFF90CAF9),
    standardModeContainer: Color(0xFF0D47A1),
    onStandardModeContainer: Color(0xFFE3F2FD),
    fsMode: Color(0xFFCE93D8),
    fsModeContainer: Color(0xFF4A148C),
    onFsModeContainer: Color(0xFFF3E5F5),
    simulationBanner: Color(0xFF332900),
    onSimulationBanner: Color(0xFFFFE082),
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
    );
  }
}

class AppTheme {
  static const _seedBlue = Color(0xFF1565C0);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seedBlue,
      brightness: Brightness.light,
      surface: const Color(0xFFF6F8FA), // Preserves your light grey background
    );
    return _baseTheme(scheme, ClinicalPalette.light).copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
    );
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seedBlue,
      brightness: Brightness.dark,
    );
    return _baseTheme(scheme, ClinicalPalette.dark);
  }

  static ThemeData _baseTheme(ColorScheme scheme, ClinicalPalette clinical) {
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12), // Preserves your 12px radius
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [clinical],
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        margin: EdgeInsets.zero,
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}
