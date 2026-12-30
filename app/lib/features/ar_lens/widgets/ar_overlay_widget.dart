import 'package:flutter/material.dart';

import '../../../design/components/liquid_glass.dart';
import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../models/ar_lens_models.dart';

/// Interactive HUD layer rendered on top of the live camera preview in Apple
/// iOS 26 Liquid Glass camera aesthetic (`03_camera_ar.png`).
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
    final topInset = MediaQuery.paddingOf(context).top + 60;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);

        return Stack(
          fit: StackFit.expand,
          children: [
            // 1. Minimal crisp white spine outlines
            CustomPaint(
              size: size,
              painter: _ArHudPainter(
                items: items,
                semantic: context.spineColors,
              ),
            ),

            // 2. Frosted Apple Glass interactive pills
            for (final item in items) _buildInteractiveBadge(context, item, size),

            // 3. Status indicator pill below the top camera bar
            Positioned(
              top: topInset,
              right: 16,
              child: LiquidGlassSurface(
                clearOverMedia: true,
                borderRadius: BorderRadius.circular(SpineRadius.chip),
                padding: const EdgeInsets.symmetric(
                  horizontal: SpineSpacing.md,
                  vertical: 5,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: isProcessing
                            ? SpineColors.lightPrimary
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
                        fontSize: 10,
                        letterSpacing: 0.6,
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

    final accentColor = switch (item.status) {
      ArBookStatus.ownedRead => SpineColors.lightMatched,
      ArBookStatus.ownedUnread => SpineColors.lightReview,
      ArBookStatus.notOwned => SpineColors.lightPrimary,
    };

    final icon = switch (item.status) {
      ArBookStatus.ownedRead => Icons.check_circle_rounded,
      ArBookStatus.ownedUnread => Icons.bookmark_rounded,
      ArBookStatus.notOwned => Icons.add_circle_rounded,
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

    final top = (rect.top - 34).clamp(10.0, size.height - 44);
    final left = rect.left.clamp(10.0, (size.width - 160).clamp(10.0, size.width));
    final bookTitle = item.matchedTitle ?? item.rawText;

    return Positioned(
      top: top,
      left: left,
      child: Semantics(
        button: true,
        label: '$bookTitle — $label',
        excludeSemantics: true,
        child: ApplePressScale(
          pressedScale: 0.94,
          onTap: () => onTapItem?.call(item),
          child: Container(
            constraints: const BoxConstraints(minHeight: 28),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xEBFFFFFF),
              borderRadius: BorderRadius.circular(SpineRadius.chip),
              border: Border.all(
                color: Colors.white,
                width: 0.75,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2E000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: accentColor),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: SpineTypography.metadataCaps.copyWith(
                    color: const Color(0xFF1C1C1E),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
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

      final fillPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(10)),
        fillPaint,
      );

      final borderPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(10)),
        borderPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArHudPainter oldDelegate) {
    return oldDelegate.items != items;
  }
}
