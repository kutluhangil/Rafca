import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/colors.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';
import 'liquid_glass.dart';

/// The two button weights Rafça uses.
enum SpineButtonVariant {
  /// Solid Apple Blue fill, crisp white text, zero shadow.
  primary,

  /// Clean hairline-bordered transparent action for secondary flows.
  secondary,
}

/// Rafça's primary action button with Apple iOS 26 geometry and tactile
/// pointer-down press feedback.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.variant = SpineButtonVariant.primary,
    this.icon,
    this.expand = true,
    super.key,
  });

  /// The label, already localised. Uppercased for display.
  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Which weight this button carries.
  final SpineButtonVariant variant;

  /// Optional leading glyph.
  final IconData? icon;

  /// Whether the button fills the width it is given.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.spineColors;
    final enabled = onPressed != null;

    final (background, foreground, border) = switch (variant) {
      SpineButtonVariant.primary => (
        colors.brass,
        colors.onBrass,
        colors.brass,
      ),
      SpineButtonVariant.secondary => (
        Colors.transparent,
        scheme.primary,
        colors.hairline,
      ),
    };

    final style = ButtonStyle(
      backgroundColor: WidgetStatePropertyAll(
        enabled ? background : background.withValues(alpha: 0.38),
      ),
      foregroundColor: WidgetStatePropertyAll(
        enabled ? foreground : foreground.withValues(alpha: 0.38),
      ),
      overlayColor: WidgetStatePropertyAll(foreground.withValues(alpha: 0.06)),
      splashFactory: NoSplash.splashFactory,
      side: WidgetStatePropertyAll(
        BorderSide(
          color: enabled ? border : border.withValues(alpha: 0.38),
          width: SpineBorders.hairline,
        ),
      ),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(SpineRadius.button)),
        ),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: SpineSpacing.lg,
          vertical: SpineSpacing.base,
        ),
      ),
      textStyle: WidgetStatePropertyAll(
        SpineTypography.metadataCaps.copyWith(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.35,
        ),
      ),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      animationDuration: context.motion(SpineMotion.stateChange),
      minimumSize: const WidgetStatePropertyAll(Size(0, 50)),
      tapTargetSize: MaterialTapTargetSize.padded,
    );

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18),
          const SizedBox(width: SpineSpacing.sm),
        ],
        Flexible(
          child: Text(
            uppercaseForLocale(label, Localizations.maybeLocaleOf(context)),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return ApplePressScale(
      enabled: enabled,
      pressedScale: 0.97,
      child: TextButton(onPressed: onPressed, style: style, child: content),
    );
  }
}
