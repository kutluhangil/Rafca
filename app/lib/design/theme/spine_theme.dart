import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Builds Rafça's Apple iOS 26 Light and Dark themes.
///
/// Light uses the clean iOS grouped palette (`#F2F2F7` canvas, `#FFFFFF` cards,
/// `#0088FF` Apple Blue tint). Dark uses Apple's `#000000` / `#1C1C1E` /
/// `#2C2C2E` ladder.
abstract final class SpineTheme {
  const SpineTheme._();

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    scheme: _darkScheme,
    semantic: SpineSemanticColors.dark,
  );

  static ThemeData get light => _build(
    brightness: Brightness.light,
    scheme: _lightScheme,
    semantic: SpineSemanticColors.light,
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: SpineColors.darkPrimary,
    onPrimary: SpineColors.darkOnPrimary,
    primaryContainer: SpineColors.darkPrimaryContainer,
    onPrimaryContainer: SpineColors.darkOnPrimaryContainer,
    inversePrimary: SpineColors.darkInversePrimary,
    secondary: SpineColors.darkSecondary,
    onSecondary: SpineColors.darkOnSecondary,
    secondaryContainer: SpineColors.darkSecondaryContainer,
    onSecondaryContainer: SpineColors.darkOnSecondaryContainer,
    tertiary: SpineColors.darkTertiary,
    onTertiary: SpineColors.darkOnTertiary,
    tertiaryContainer: SpineColors.darkTertiaryContainer,
    onTertiaryContainer: SpineColors.darkOnTertiaryContainer,
    error: SpineColors.darkError,
    onError: SpineColors.darkOnError,
    errorContainer: SpineColors.darkErrorContainer,
    onErrorContainer: SpineColors.darkOnErrorContainer,
    surface: SpineColors.darkSurface,
    onSurface: SpineColors.darkOnSurface,
    onSurfaceVariant: SpineColors.darkOnSurfaceVariant,
    surfaceDim: SpineColors.darkSurfaceDim,
    surfaceBright: SpineColors.darkSurfaceBright,
    surfaceContainerLowest: SpineColors.darkSurfaceContainerLowest,
    surfaceContainerLow: SpineColors.darkSurfaceContainerLow,
    surfaceContainer: SpineColors.darkSurfaceContainer,
    surfaceContainerHigh: SpineColors.darkSurfaceContainerHigh,
    surfaceContainerHighest: SpineColors.darkSurfaceContainerHighest,
    inverseSurface: SpineColors.darkInverseSurface,
    onInverseSurface: SpineColors.darkInverseOnSurface,
    outline: SpineColors.darkOutline,
    outlineVariant: SpineColors.darkOutlineVariant,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: SpineColors.lightPrimary,
    onPrimary: SpineColors.lightOnPrimary,
    primaryContainer: SpineColors.lightPrimaryContainer,
    onPrimaryContainer: SpineColors.lightOnPrimaryContainer,
    inversePrimary: SpineColors.lightInversePrimary,
    secondary: SpineColors.lightSecondary,
    onSecondary: SpineColors.lightOnSecondary,
    secondaryContainer: SpineColors.lightSecondaryContainer,
    onSecondaryContainer: SpineColors.lightOnSecondaryContainer,
    tertiary: SpineColors.lightTertiary,
    onTertiary: SpineColors.lightOnTertiary,
    tertiaryContainer: SpineColors.lightTertiaryContainer,
    onTertiaryContainer: SpineColors.lightOnTertiaryContainer,
    error: SpineColors.lightError,
    onError: SpineColors.lightOnError,
    errorContainer: SpineColors.lightErrorContainer,
    onErrorContainer: SpineColors.lightOnErrorContainer,
    surface: SpineColors.lightSurface,
    onSurface: SpineColors.lightOnSurface,
    onSurfaceVariant: SpineColors.lightOnSurfaceVariant,
    surfaceDim: SpineColors.lightSurfaceDim,
    surfaceBright: SpineColors.lightSurfaceBright,
    surfaceContainerLowest: SpineColors.lightSurfaceContainerLowest,
    surfaceContainerLow: SpineColors.lightSurfaceContainerLow,
    surfaceContainer: SpineColors.lightSurfaceContainer,
    surfaceContainerHigh: SpineColors.lightSurfaceContainerHigh,
    surfaceContainerHighest: SpineColors.lightSurfaceContainerHighest,
    inverseSurface: SpineColors.lightInverseSurface,
    onInverseSurface: SpineColors.lightInverseOnSurface,
    outline: SpineColors.lightOutline,
    outlineVariant: SpineColors.lightOutlineVariant,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required SpineSemanticColors semantic,
  }) {
    final textTheme = SpineTypography.textTheme(
      scheme.onSurface,
      scheme.onSurfaceVariant,
    );
    final hairline = BorderSide(
      color: semantic.hairline,
      width: SpineBorders.hairline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      textTheme: textTheme,
      fontFamily: SpineTypography.inter,
      // Apple HIG: instant press dim/scale instead of Android Material ripples.
      splashFactory: NoSplash.splashFactory,
      highlightColor: scheme.onSurface.withValues(alpha: 0.05),
      extensions: [semantic],

      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: scheme.onSurface),
        titleTextStyle: textTheme.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SpineRadius.card),
          side: BorderSide(
            color: semantic.hairline.withValues(alpha: 0.55),
            width: SpineBorders.hairline,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: semantic.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: hairline,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: semantic.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: scheme.outline.withValues(alpha: 0.45),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(SpineRadius.sheet),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SpineRadius.card),
        ),
        labelTextStyle: WidgetStatePropertyAll(
          SpineTypography.bodyMedium.copyWith(color: scheme.onSurface),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: semantic.hairline,
        thickness: SpineBorders.hairline,
        space: SpineBorders.hairline,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          textStyle: SpineTypography.bodyLarge.copyWith(
            fontWeight: FontWeight.w600,
          ),
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SpineRadius.button),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          backgroundColor: scheme.surfaceContainerHigh,
          elevation: 0,
          textStyle: SpineTypography.bodyLarge.copyWith(
            fontWeight: FontWeight.w600,
          ),
          minimumSize: const Size.fromHeight(50),
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SpineRadius.button),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: SpineTypography.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return scheme.surfaceContainerLowest;
            }
            return scheme.surfaceContainerHigh;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return scheme.onSurface;
            }
            return scheme.onSurfaceVariant;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: semantic.hairline)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SpineRadius.chip),
            ),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: scheme.onSurface,
        side: BorderSide.none,
        elevation: 0,
        pressElevation: 0,
        labelStyle: textTheme.bodySmall!,
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        contentPadding: const EdgeInsets.symmetric(vertical: SpineSpacing.md),
        labelStyle: SpineTypography.bodySmall.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        hintStyle: textTheme.bodyMedium!.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        enabledBorder: UnderlineInputBorder(borderSide: hairline),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: scheme.primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStatePropertyAll(textTheme.bodySmall),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium!.copyWith(
          color: scheme.onInverseSurface,
        ),
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SpineRadius.button),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHigh,
      ),
    );
  }
}
