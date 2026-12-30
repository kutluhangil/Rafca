import 'package:flutter/material.dart';

/// Colour tokens for Rafça following Apple HIG + iOS 26 Liquid Glass.
///
/// Authority: `docs/design-v3-apple/` (Google Stitch Apple Liquid Glass V3).
/// Light mode uses the iOS system grouped canvas (`#F2F2F7`) with opaque pure
/// white content cards (`#FFFFFF`) and Apple Blue (`#0088FF`) reserved strictly
/// for interactive chrome. Dark mode uses Apple's `#000000` / `#1C1C1E` /
/// `#2C2C2E` step ladder.
abstract final class SpineColors {
  const SpineColors._();

  // --- Light: Apple iOS 26 System Grouped (Primary) ------------------------

  static const lightSurface = Color(0xFFF2F2F7);
  static const lightSurfaceDim = Color(0xFFE5E5EA);
  static const lightSurfaceBright = Color(0xFFFFFFFF);
  static const lightSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const lightSurfaceContainerLow = Color(0xFFFFFFFF);
  static const lightSurfaceContainer = Color(0xFFF7F7FA);
  static const lightSurfaceContainerHigh = Color(0xFFE5E5EA);
  static const lightSurfaceContainerHighest = Color(0xFFD1D1D6);
  static const lightOnSurface = Color(0xFF1C1C1E);
  static const lightOnSurfaceVariant = Color(0xFF636366);
  static const lightInverseSurface = Color(0xFF1C1C1E);
  static const lightInverseOnSurface = Color(0xFFF5F5F7);
  static const lightOutline = Color(0xFF8E8E93);
  static const lightOutlineVariant = Color(0xFFD1D1D6);

  static const lightPrimary = Color(0xFF0088FF);
  static const lightOnPrimary = Color(0xFFFFFFFF);
  static const lightPrimaryContainer = Color(0xFFE5F2FF);
  static const lightOnPrimaryContainer = Color(0xFF0055B3);
  static const lightInversePrimary = Color(0xFF66B8FF);

  static const lightSecondary = Color(0xFF34C759);
  static const lightOnSecondary = Color(0xFFFFFFFF);
  static const lightSecondaryContainer = Color(0xFFE6F8EB);
  static const lightOnSecondaryContainer = Color(0xFF186A2E);

  static const lightTertiary = Color(0xFFFF8D28);
  static const lightOnTertiary = Color(0xFFFFFFFF);
  static const lightTertiaryContainer = Color(0xFFFFF1E4);
  static const lightOnTertiaryContainer = Color(0xFF9A4D00);

  static const lightError = Color(0xFFFF383C);
  static const lightOnError = Color(0xFFFFFFFF);
  static const lightErrorContainer = Color(0xFFFFEAEB);
  static const lightOnErrorContainer = Color(0xFFB31B1F);

  static const lightMatched = Color(0xFF248A3D);
  static const lightReview = Color(0xFFC96A00);
  static const lightUnknown = Color(0xFFD70015);

  // --- Dark: Apple iOS 26 Dark Mode ----------------------------------------

  static const darkSurface = Color(0xFF000000);
  static const darkSurfaceDim = Color(0xFF000000);
  static const darkSurfaceBright = Color(0xFF3A3A3C);
  static const darkSurfaceContainerLowest = Color(0xFF0C0C0E);
  static const darkSurfaceContainerLow = Color(0xFF1C1C1E);
  static const darkSurfaceContainer = Color(0xFF242426);
  static const darkSurfaceContainerHigh = Color(0xFF2C2C2E);
  static const darkSurfaceContainerHighest = Color(0xFF3A3A3C);
  static const darkOnSurface = Color(0xFFF5F5F7);
  static const darkOnSurfaceVariant = Color(0xFFAEAEB2);
  static const darkInverseSurface = Color(0xFFF5F5F7);
  static const darkInverseOnSurface = Color(0xFF1C1C1E);
  static const darkOutline = Color(0xFF8E8E93);
  static const darkOutlineVariant = Color(0xFF38383A);

  static const darkPrimary = Color(0xFF0091FF);
  static const darkOnPrimary = Color(0xFFFFFFFF);
  static const darkPrimaryContainer = Color(0xFF0091FF);
  static const darkOnPrimaryContainer = Color(0xFFFFFFFF);
  static const darkInversePrimary = Color(0xFF0066CC);

  static const darkSecondary = Color(0xFF30D158);
  static const darkOnSecondary = Color(0xFF003812);
  static const darkSecondaryContainer = Color(0xFF163820);
  static const darkOnSecondaryContainer = Color(0xFF98F0AE);

  static const darkTertiary = Color(0xFFFF9230);
  static const darkOnTertiary = Color(0xFF421E00);
  static const darkTertiaryContainer = Color(0xFF472708);
  static const darkOnTertiaryContainer = Color(0xFFFFCFA3);

  static const darkError = Color(0xFFFF453A);
  static const darkOnError = Color(0xFFFFFFFF);
  static const darkErrorContainer = Color(0xFF4A1514);
  static const darkOnErrorContainer = Color(0xFFFFB4AB);

  static const darkMatched = Color(0xFF30D158);
  static const darkReview = Color(0xFFFF9F0A);
  static const darkUnknown = Color(0xFFFF453A);
}

/// Semantic & Liquid Glass tokens extending Material's [ColorScheme].
@immutable
class SpineSemanticColors extends ThemeExtension<SpineSemanticColors> {
  const SpineSemanticColors({
    required this.matched,
    required this.review,
    required this.unknown,
    required this.hairline,
    required this.surfaceRaised,
    required this.topEdgeGlow,
    required this.brass,
    required this.onBrass,
    required this.glassFill,
    required this.glassBorder,
    required this.glassShadow,
  });

  /// MATCHED status colour (Apple System Green).
  final Color matched;

  /// REVIEW / ON LOAN status colour (Apple System Orange).
  final Color review;

  /// UNKNOWN / destructive status colour (Apple System Red).
  final Color unknown;

  /// Subtle iOS hairline separator.
  final Color hairline;

  /// Elevated sheet / popover background.
  final Color surfaceRaised;

  /// Specular top-edge highlight for Liquid Glass surfaces.
  final Color topEdgeGlow;

  /// Primary interactive tint (Apple Blue `#0088FF` / `#0091FF`).
  /// Identifier kept as `brass` for backward compatibility across features.
  final Color brass;

  /// Foreground sitting on [brass].
  final Color onBrass;

  /// Translucent fill for floating Liquid Glass chrome.
  final Color glassFill;

  /// Subtle outer rim for floating Liquid Glass chrome.
  final Color glassBorder;

  /// Soft floating shadow beneath detached Liquid Glass islands.
  final Color glassShadow;

  static const dark = SpineSemanticColors(
    matched: SpineColors.darkMatched,
    review: SpineColors.darkReview,
    unknown: SpineColors.darkUnknown,
    hairline: SpineColors.darkOutlineVariant,
    surfaceRaised: SpineColors.darkSurfaceContainerHigh,
    topEdgeGlow: Color(0x28FFFFFF),
    brass: SpineColors.darkPrimary,
    onBrass: SpineColors.darkOnPrimary,
    glassFill: Color(0xC21C1C1E),
    glassBorder: Color(0x29FFFFFF),
    glassShadow: Color(0x52000000),
  );

  static const light = SpineSemanticColors(
    matched: SpineColors.lightMatched,
    review: SpineColors.lightReview,
    unknown: SpineColors.lightUnknown,
    hairline: Color(0x243C3C43),
    surfaceRaised: SpineColors.lightSurfaceContainerLowest,
    topEdgeGlow: Color(0xD9FFFFFF),
    brass: SpineColors.lightPrimary,
    onBrass: SpineColors.lightOnPrimary,
    glassFill: Color(0xC4FFFFFF),
    glassBorder: Color(0x1A000000),
    glassShadow: Color(0x1A000000),
  );

  @override
  SpineSemanticColors copyWith({
    Color? matched,
    Color? review,
    Color? unknown,
    Color? hairline,
    Color? surfaceRaised,
    Color? topEdgeGlow,
    Color? brass,
    Color? onBrass,
    Color? glassFill,
    Color? glassBorder,
    Color? glassShadow,
  }) {
    return SpineSemanticColors(
      matched: matched ?? this.matched,
      review: review ?? this.review,
      unknown: unknown ?? this.unknown,
      hairline: hairline ?? this.hairline,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      topEdgeGlow: topEdgeGlow ?? this.topEdgeGlow,
      brass: brass ?? this.brass,
      onBrass: onBrass ?? this.onBrass,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      glassShadow: glassShadow ?? this.glassShadow,
    );
  }

  @override
  SpineSemanticColors lerp(SpineSemanticColors? other, double t) {
    if (other == null) return this;
    return SpineSemanticColors(
      matched: Color.lerp(matched, other.matched, t)!,
      review: Color.lerp(review, other.review, t)!,
      unknown: Color.lerp(unknown, other.unknown, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      topEdgeGlow: Color.lerp(topEdgeGlow, other.topEdgeGlow, t)!,
      brass: Color.lerp(brass, other.brass, t)!,
      onBrass: Color.lerp(onBrass, other.onBrass, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassShadow: Color.lerp(glassShadow, other.glassShadow, t)!,
    );
  }
}

/// Reads the Rafça semantic colours off the ambient theme.
extension SpineSemanticColorsX on BuildContext {
  SpineSemanticColors get spineColors =>
      Theme.of(this).extension<SpineSemanticColors>()!;
}
