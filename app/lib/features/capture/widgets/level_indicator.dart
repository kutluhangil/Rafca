import 'package:flutter/material.dart';

import '../../../design/components/liquid_glass.dart';
import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';

/// Roll & pitch spirit-level indicator in Apple iOS 26 clear Liquid Glass style.
class LevelIndicator extends StatelessWidget {
  const LevelIndicator({
    super.key,
    required this.roll,
    required this.pitch,
    this.maxTiltDegrees = 7.0,
    this.label,
  });

  final double roll;
  final double pitch;
  final double maxTiltDegrees;
  final String? label;

  bool get isLeveled =>
      roll.abs() <= maxTiltDegrees && pitch.abs() <= maxTiltDegrees;

  @override
  Widget build(BuildContext context) {
    final dotColor =
        isLeveled ? SpineColors.darkMatched : SpineColors.darkReview;
    final defaultLabel = isLeveled
        ? 'PARALEL / LEVEL'
        : 'RAFA PARALEL TUTUN / HOLD PARALLEL';
    final text = label ?? defaultLabel;

    return Semantics(
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: LiquidGlassSurface(
        clearOverMedia: true,
        borderRadius: BorderRadius.circular(SpineRadius.chip),
        padding: const EdgeInsets.symmetric(
          horizontal: SpineSpacing.md,
          vertical: 6,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: SpineSpacing.sm),
            Flexible(
              child: Text(
                uppercaseForLocale(
                  text,
                  Localizations.maybeLocaleOf(context),
                ),
                style: SpineTypography.metadataCaps.copyWith(
                  color: Colors.white,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
