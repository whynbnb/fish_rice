import 'package:material_ui/material_ui.dart';

class AppColors {
  static const whale = Color(0xFF4D6BFE);
  static const deep = Color(0xFF071724);
  static const ocean = Color(0xFF0D2A3D);
  static const orange = Color(0xFFFF8A3D);
  static const rice = Color(0xFFF6EFDF);
  static const aqua = Color(0xFF22C1A6);

  static const modelPalette = <Color>[
    Color(0xFF6C8CFF),
    Color(0xFFFF9A4D),
    Color(0xFF2FCBAA),
    Color(0xFFB08CFF),
    Color(0xFFF472B6),
    Color(0xFFF5C64F),
    Color(0xFF4FC3F7),
    Color(0xFF7ED957),
  ];

  static Color modelColor(int index, Brightness brightness) {
    final color = modelPalette[index % modelPalette.length];
    return brightness == Brightness.dark ? color : _darken(color, 0.12);
  }

  static Color _darken(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }
}

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(
    seedColor: AppColors.whale,
    brightness: brightness,
  );

  final scheme = base.copyWith(
    primary: isDark ? const Color(0xFF8AA4FF) : const Color(0xFF2A4FA8),
    onPrimary: isDark ? const Color(0xFF0A1B2A) : Colors.white,
    primaryContainer: isDark
        ? const Color(0xFF1B3B6B)
        : const Color(0xFFDCE6FF),
    onPrimaryContainer: isDark
        ? const Color(0xFFD7E2FF)
        : const Color(0xFF0D2A57),
    secondary: isDark ? const Color(0xFFFFA25E) : const Color(0xFFC9611C),
    onSecondary: isDark ? const Color(0xFF2A1405) : Colors.white,
    secondaryContainer: isDark
        ? const Color(0xFF4A2A12)
        : const Color(0xFFFFE3CE),
    onSecondaryContainer: isDark
        ? const Color(0xFFFFDCC4)
        : const Color(0xFF4A2008),
    tertiary: isDark ? const Color(0xFF56D7BC) : const Color(0xFF0F8571),
    surface: isDark ? const Color(0xFF0E2333) : const Color(0xFFFFFFFF),
    onSurface: isDark ? const Color(0xFFE7F1F8) : const Color(0xFF102433),
    surfaceContainerLowest: isDark
        ? const Color(0xFF081A27)
        : const Color(0xFFFBF8F0),
    surfaceContainerLow: isDark
        ? const Color(0xFF0C1F2E)
        : const Color(0xFFF7F2E7),
    surfaceContainer: isDark
        ? const Color(0xFF102838)
        : const Color(0xFFF1EBDD),
    surfaceContainerHigh: isDark
        ? const Color(0xFF163346)
        : const Color(0xFFEAE3D4),
    surfaceContainerHighest: isDark
        ? const Color(0xFF1C3C51)
        : const Color(0xFFE3DCCB),
    outline: isDark ? const Color(0xFF3D5A6E) : const Color(0xFFC9C0AC),
    outlineVariant: isDark ? const Color(0xFF243F52) : const Color(0xFFE2DACC),
    error: isDark ? const Color(0xFFFF8A8A) : const Color(0xFFC43D3D),
  );

  final textTheme =
      (isDark
              ? Typography.material2021(platform: TargetPlatform.iOS).white
              : Typography.material2021(platform: TargetPlatform.iOS).black)
          .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: isDark ? AppColors.deep : const Color(0xFFF8F3E8),
    textTheme: textTheme.copyWith(
      displayLarge: textTheme.displayLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2,
      ),
      displayMedium: textTheme.displayMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
      ),
      headlineMedium: textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      titleMedium: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: textTheme.bodyMedium?.copyWith(height: 1.45),
      labelLarge: textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.6),
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: TextStyle(
        color: scheme.onSurface.withValues(alpha: 0.4),
        fontWeight: FontWeight.w400,
      ),
      labelStyle: TextStyle(color: scheme.onSurface.withValues(alpha: 0.65)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
        side: WidgetStatePropertyAll(
          BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.8)),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary.withValues(alpha: isDark ? 0.22 : 0.10);
          }
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return scheme.primary;
          return scheme.onSurface.withValues(alpha: 0.7);
        }),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 5,
      activeTrackColor: scheme.primary,
      inactiveTrackColor: scheme.surfaceContainerHighest,
      thumbColor: isDark ? Colors.white : scheme.primary,
      overlayColor: scheme.primary.withValues(alpha: 0.12),
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark
          ? const Color(0xFF1B3C51)
          : const Color(0xFF183A4E),
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
      side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: TextStyle(
        color: scheme.onSurface.withValues(alpha: 0.8),
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    ),
  );
}
