import 'package:flutter/material.dart';

import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../models/ar_lens_models.dart';

/// Interactive HUD layer rendered on top of the live camera preview.
class ArOverlayWidget extends StatelessWidget {
  const ArOverlayWidget({
    super.key,
    required this.items,
    this.onTapItem,
    this.isProcessing = false,
  });

  final List<ArDetectedItem> items;
  final ValueChanged<ArDetectedItem>? onTapItem;
  final bool isProcessing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final topInset = MediaQuery.paddingOf(context).top + 56;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);

        return Stack(
          fit: StackFit.expand,
          children: [
            // 1. HUD Canvas Painter
            CustomPaint(
              size: size,
              painter: _ArHudPainter(
                items: items,
                semantic: context.spineColors,
              ),
            ),

            // 2. Interactive Badges Layer
            for (final item in items) _buildInteractiveBadge(context, item, size),

            // 3. Status indicator pill below the top camera bar
            Positioned(
              top: topInset,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: SpineSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(SpineRadius.chip),
                  border: Border.all(
                    color: isProcessing ? context.spineColors.brass : Colors.white30,
                    width: SpineBorders.hairline,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isProcessing
                            ? context.spineColors.brass
                            : SpineColors.darkMatched,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isProcessing
                          ? uppercaseForLocale(
                              l10n?.processing ?? 'TARANIYOR',
                              locale,
                            )
                          : uppercaseForLocale(
                              l10n?.arLensTitle ?? 'CANLI AR LENSİ',
                              locale,
                            ),
                      style: SpineTypography.metadataCaps.copyWith(
                        color: Colors.white,
                        fontSize: 9,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInteractiveBadge(
    BuildContext context,
    ArDetectedItem item,
    Size size,
  ) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final rect = Rect.fromLTRB(
      item.normalizedRect.left * size.width,
      item.normalizedRect.top * size.height,
      item.normalizedRect.right * size.width,
      item.normalizedRect.bottom * size.height,
    );

    final semantic = context.spineColors;
    final color = switch (item.status) {
      ArBookStatus.ownedRead => SpineColors.darkMatched,
      ArBookStatus.ownedUnread => semantic.brass,
      ArBookStatus.notOwned => const Color(0xFFE8E1DD),
    };

    final icon = switch (item.status) {
      ArBookStatus.ownedRead => Icons.check_circle,
      ArBookStatus.ownedUnread => Icons.bookmark,
      ArBookStatus.notOwned => Icons.add_circle_outline,
    };

    final label = switch (item.status) {
      ArBookStatus.ownedRead => uppercaseForLocale(
          l10n?.arStatusOwnedRead ?? 'KÜTÜPHANEDE (OKUNDU)',
          locale,
        ),
      ArBookStatus.ownedUnread => uppercaseForLocale(
          l10n?.arStatusOwnedUnread ?? 'OKUNACAK',
          locale,
        ),
      ArBookStatus.notOwned => uppercaseForLocale(
          l10n?.arAddToWishlist ?? 'LİSTEYE EKLE',
          locale,
        ),
    };

    final top = (rect.top - 32).clamp(10.0, size.height - 44);
    final left = rect.left.clamp(10.0, (size.width - 160).clamp(10.0, size.width));
    final bookTitle = item.matchedTitle ?? item.rawText;

    return Positioned(
      top: top,
      left: left,
      child: Semantics(
        button: true,
        label: '$bookTitle — $label',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => onTapItem?.call(item),
          child: Container(
            constraints: const BoxConstraints(minHeight: 28),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(SpineRadius.chip),
              border: Border.all(color: color, width: 1.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: SpineTypography.metadataCaps.copyWith(
                    color: color,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArHudPainter extends CustomPainter {
  const _ArHudPainter({
    required this.items,
    required this.semantic,
  });

  final List<ArDetectedItem> items;
  final SpineSemanticColors semantic;

  @override
  void paint(Canvas canvas, Size size) {
    for (final item in items) {
      final rect = Rect.fromLTRB(
        item.normalizedRect.left * size.width,
        item.normalizedRect.top * size.height,
        item.normalizedRect.right * size.width,
        item.normalizedRect.bottom * size.height,
      );

      final color = switch (item.status) {
        ArBookStatus.ownedRead => SpineColors.darkMatched,
        ArBookStatus.ownedUnread => semantic.brass,
        ArBookStatus.notOwned => const Color(0xFFE8E1DD),
      };

      // Shaded background box
      final fillPaint = Paint()
        ..color = color.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(SpineRadius.thumbnail)),
        fillPaint,
      );

      // Border outline
      final borderPaint = Paint()
        ..color = color.withValues(alpha: 0.85)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(SpineRadius.thumbnail)),
        borderPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArHudPainter oldDelegate) {
    return oldDelegate.items != items;
  }
}
