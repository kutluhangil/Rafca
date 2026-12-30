import 'package:flutter/material.dart';

import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';

/// Top banner displayed when items require user review or correction.
///
/// Implements BLUEPRINT §8 invariant: UNKNOWN and REVIEW items never pollute
/// the clean library catalog, staying in this banner until resolved.
class PendingReviewsBanner extends StatelessWidget {
  const PendingReviewsBanner({
    super.key,
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();

    final semantic = context.spineColors;
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final headline = uppercaseForLocale(
      l10n?.pendingReviewBanner(count) ?? '$count BEKLEYEN ÖĞE',
      locale,
    );
    final subtitle = l10n?.reviewItemSubtitle ??
        'İnceleme veya düzeltme gerektiren taranmış kitap sırtları var.';

    final isLight = Theme.of(context).brightness == Brightness.light;
    return Semantics(
      button: true,
      label: '$headline. $subtitle',
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: SpineSpacing.pageMargin,
          vertical: SpineSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(SpineRadius.card),
          border: Border.all(
            color: semantic.review.withValues(alpha: 0.45),
            width: SpineBorders.hairline,
          ),
          boxShadow: isLight
              ? const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 12,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(SpineRadius.card),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SpineSpacing.base,
                vertical: SpineSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(SpineSpacing.xs),
                    decoration: BoxDecoration(
                      color: semantic.review.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      color: semantic.review,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: SpineSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          headline,
                          style: SpineTypography.metadataCaps.copyWith(
                            color: semantic.review,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: SpineTypography.bodySmall.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: semantic.review,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
