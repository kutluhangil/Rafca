import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafca/design/theme/spine_theme.dart';
import 'package:rafca/design/tokens/colors.dart';
import 'package:rafca/design/tokens/typography.dart';

void main() {
  group('SpineTheme.dark', () {
    final theme = SpineTheme.dark;

    test('carries the Apple iOS 26 dark palette, not a seeded approximation', () {
      expect(theme.colorScheme.surface, const Color(0xFF000000));
      expect(theme.colorScheme.surfaceContainerLow, const Color(0xFF1C1C1E));
      expect(theme.colorScheme.primary, const Color(0xFF0091FF));
      expect(theme.colorScheme.onSurface, const Color(0xFFF5F5F7));
      expect(theme.colorScheme.onSurfaceVariant, const Color(0xFFAEAEB2));
      expect(theme.colorScheme.outlineVariant, const Color(0xFF38383A));
    });

    test('exposes the semantic and Liquid Glass colours as a theme extension', () {
      final semantic = theme.extension<SpineSemanticColors>();
      expect(semantic, isNotNull);
      expect(semantic!.matched, const Color(0xFF30D158));
      expect(semantic.review, const Color(0xFFFF9F0A));
      expect(semantic.unknown, const Color(0xFFFF453A));
      expect(semantic.glassFill, const Color(0xC21C1C1E));
    });

    test('uses zero Material elevation and disables Android ripples', () {
      expect(theme.splashFactory, NoSplash.splashFactory);
      expect(theme.appBarTheme.elevation, 0);
      expect(theme.appBarTheme.scrolledUnderElevation, 0);
      expect(theme.cardTheme.elevation, 0);
      expect(theme.dialogTheme.elevation, 0);
      expect(theme.bottomSheetTheme.elevation, 0);
      expect(theme.bottomSheetTheme.modalElevation, 0);
      expect(theme.chipTheme.elevation, 0);
      expect(theme.snackBarTheme.elevation, 0);
    });

    test(
      'suppresses Material 3 surface tint, which would wash the palette',
      () {
        expect(theme.appBarTheme.surfaceTintColor, Colors.transparent);
        expect(theme.cardTheme.surfaceTintColor, Colors.transparent);
        expect(theme.bottomSheetTheme.surfaceTintColor, Colors.transparent);
      },
    );

    test('sheets round only their top corners', () {
      final shape = theme.bottomSheetTheme.shape! as RoundedRectangleBorder;
      expect(
        shape.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(24)),
      );
    });

    test('input fields have no fill and a bottom rule only', () {
      expect(theme.inputDecorationTheme.filled, isFalse);
      expect(
        theme.inputDecorationTheme.enabledBorder,
        isA<UnderlineInputBorder>(),
      );
      final focused =
          theme.inputDecorationTheme.focusedBorder! as UnderlineInputBorder;
      expect(focused.borderSide.color, theme.colorScheme.primary);
      expect(focused.borderSide.width, greaterThan(1));
    });
  });

  group('SpineTheme.light', () {
    final theme = SpineTheme.light;

    test('uses the Apple iOS 26 grouped light canvas and opaque white cards', () {
      expect(theme.colorScheme.surface, const Color(0xFFF2F2F7));
      expect(theme.colorScheme.surfaceContainerLow, const Color(0xFFFFFFFF));
      expect(theme.colorScheme.brightness, Brightness.light);
    });

    test('uses Apple Blue primary tint distinct from dark primary', () {
      expect(theme.colorScheme.primary, const Color(0xFF0088FF));
      expect(theme.colorScheme.primary, isNot(SpineColors.darkPrimary));
    });

    test('also carries the semantic and Liquid Glass extension', () {
      final semantic = theme.extension<SpineSemanticColors>();
      expect(semantic, isNotNull);
      expect(semantic!.matched, const Color(0xFF248A3D));
      expect(semantic.review, const Color(0xFFC96A00));
      expect(semantic.unknown, const Color(0xFFD70015));
      expect(semantic.glassFill, const Color(0xC4FFFFFF));
    });

    test('paints zero Material elevation', () {
      expect(theme.cardTheme.elevation, 0);
      expect(theme.appBarTheme.elevation, 0);
    });
  });

  group('SpineTypography', () {
    test('drives variable font weight through the wght axis', () {
      final wght = SpineTypography.displayLarge.fontVariations!.firstWhere(
        (v) => v.axis == 'wght',
      );
      expect(wght.value, 700);
      expect(SpineTypography.displayLarge.fontWeight, FontWeight.w700);
    });

    test('clamps optical size into Inter published opsz range [14, 32]', () {
      final displayOpsz = SpineTypography.displayLarge.fontVariations!.firstWhere(
        (v) => v.axis == 'opsz',
      );
      expect(displayOpsz.value, 32);

      final bodyOpsz = SpineTypography.bodyLarge.fontVariations!.firstWhere(
        (v) => v.axis == 'opsz',
      );
      expect(bodyOpsz.value, greaterThanOrEqualTo(14));
      expect(bodyOpsz.value, lessThanOrEqualTo(32));
    });

    test('keeps tabular monospace for machine telemetry and ISBNs', () {
      expect(SpineTypography.labelMono.fontFamily, 'IBMPlexMono');
      expect(SpineTypography.labelMono.fontSize, 12);
      expect(SpineTypography.metadataCaps.fontFamily, 'Inter');
      expect(SpineTypography.metadataCaps.fontSize, 12);
    });

    test('line heights match the Apple iOS 26 type scale', () {
      expect(SpineTypography.displayLarge.height, closeTo(41 / 34, 0.0001));
      expect(SpineTypography.bodyMedium.height, closeTo(21 / 15, 0.0001));
    });
  });
}
