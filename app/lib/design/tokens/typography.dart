import 'package:flutter/material.dart';

/// Uppercases [text] the way [locale] expects (handling Turkish dotted/dotless i).
String uppercaseForLocale(String text, Locale? locale) {
  final language = locale?.languageCode;
  if (language != 'tr' && language != 'az') return text.toUpperCase();
  return text.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
}

/// Type scale for Rafça following Apple iOS 26 HIG typography hierarchy.
///
/// Uses embedded `Inter` with SF-like optical features (`cv05`, `cv11`) and
/// size-specific negative tracking on headlines (Apple WWDC typography rules),
/// plus `IBMPlexMono` for machine-read ISBNs and scan telemetry.
abstract final class SpineTypography {
  const SpineTypography._();

  static const literata = 'Literata';
  static const inter = 'Inter';
  static const mono = 'IBMPlexMono';

  static const _interOpszRange = (min: 14.0, max: 32.0);
  static const _sfLikeFeatures = [
    FontFeature('cv05'),
    FontFeature('cv11'),
    FontFeature.tabularFigures(),
  ];

  static TextStyle _sans({
    required double size,
    required double height,
    required int weight,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: inter,
      fontSize: size,
      height: height / size,
      letterSpacing: letterSpacing,
      fontWeight: FontWeight.values[(weight ~/ 100) - 1],
      fontFeatures: _sfLikeFeatures,
      fontVariations: [
        FontVariation('wght', weight.toDouble()),
        FontVariation(
          'opsz',
          size.clamp(_interOpszRange.min, _interOpszRange.max),
        ),
      ],
    );
  }

  static TextStyle _mono({
    required double size,
    required double height,
    required FontWeight weight,
    required double letterSpacing,
  }) {
    return TextStyle(
      fontFamily: mono,
      fontSize: size,
      height: height / size,
      letterSpacing: letterSpacing,
      fontWeight: weight,
    );
  }

  /// Welcome & hero display title (iOS Large Title / Display).
  static final displayLarge = _sans(
    size: 34,
    height: 41,
    weight: 700,
    letterSpacing: -0.75,
  );

  /// Screen Large Titles (`Kütüphane`, `Raflar`, `Tarama Sonuçları`).
  static final headlineMedium = _sans(
    size: 30,
    height: 36,
    weight: 700,
    letterSpacing: -0.6,
  );

  /// Section titles & prominent book titles (iOS Title 3 / Headline).
  static final headlineSmall = _sans(
    size: 20,
    height: 25,
    weight: 600,
    letterSpacing: -0.35,
  );

  /// iOS Body / Callout (17pt).
  static final bodyLarge = _sans(
    size: 17,
    height: 22,
    weight: 400,
    letterSpacing: -0.2,
  );

  /// iOS Subheadline (15pt).
  static final bodyMedium = _sans(
    size: 15,
    height: 21,
    weight: 400,
    letterSpacing: -0.1,
  );

  /// iOS Footnote (13pt).
  static final bodySmall = _sans(
    size: 13,
    height: 18,
    weight: 500,
    letterSpacing: 0,
  );

  /// Compact section headers and machine metadata badges.
  static final metadataCaps = _sans(
    size: 12,
    height: 16,
    weight: 600,
    letterSpacing: 0.4,
  );

  /// Tabular monospace for ISBNs, confidence numbers and logs.
  static final labelMono = _mono(
    size: 12,
    height: 16,
    weight: FontWeight.w500,
    letterSpacing: 0,
  );

  /// Material TextTheme wired to the Apple iOS 26 type scale.
  static TextTheme textTheme(Color onSurface, Color onSurfaceVariant) {
    return TextTheme(
      displayLarge: displayLarge.copyWith(color: onSurface),
      headlineMedium: headlineMedium.copyWith(color: onSurface),
      headlineSmall: headlineSmall.copyWith(color: onSurface),
      titleMedium: headlineSmall.copyWith(color: onSurface, fontSize: 17),
      bodyLarge: bodyLarge.copyWith(color: onSurface),
      bodyMedium: bodyMedium.copyWith(color: onSurface),
      bodySmall: bodySmall.copyWith(color: onSurfaceVariant),
      labelLarge: labelMono.copyWith(color: onSurface),
      labelMedium: metadataCaps.copyWith(color: onSurfaceVariant),
      labelSmall: metadataCaps.copyWith(color: onSurfaceVariant),
    );
  }
}
