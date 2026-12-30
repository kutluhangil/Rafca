import 'package:flutter/material.dart';

import '../../../design/components/liquid_glass.dart';
import '../../../design/components/shelf_strip.dart';
import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../models/library_models.dart';

/// Shelf card per SPINE_BLUEPRINT.md and shelves_list mockup (Image 14).
class ShelfCard extends StatelessWidget {
  const ShelfCard({
    super.key,
    required this.shelf,
    required this.onTap,
    this.onDelete,
    this.onShare,
  });

  final LibraryShelf shelf;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final semantic = context.spineColors;
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    final bars = shelf.spineColors.isNotEmpty
        ? [
            for (final hex in shelf.spineColors)
              ShelfStripBar(
                color: _parseHex(hex),
                width: 1.0,
              ),
          ]
        : null;

    final isLight = Theme.of(context).brightness == Brightness.light;

    return ApplePressScale(
      pressedScale: 0.985,
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(SpineRadius.card),
          border: Border.all(
            color: semantic.hairline.withValues(alpha: isLight ? 0.55 : 0.7),
            width: SpineBorders.hairline,
          ),
          boxShadow: isLight
              ? const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 14,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            splashFactory: NoSplash.splashFactory,
            borderRadius: BorderRadius.circular(SpineRadius.card),
            child: Padding(
              padding: const EdgeInsets.all(SpineSpacing.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shelf.name,
                              style: SpineTypography.headlineSmall.copyWith(
                                color: scheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: SpineSpacing.xs),
                            Text(
                              l10n?.bookCount(shelf.bookCount) ??
                                  '${shelf.bookCount} CİLT',
                              style: SpineTypography.bodySmall.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (onDelete != null || onShare != null)
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                        onSelected: (val) {
                          if (val == 'share') onShare?.call();
                          if (val == 'delete') onDelete?.call();
                        },
                        itemBuilder: (context) => [
                          if (onShare != null)
                            PopupMenuItem(
                              value: 'share',
                              child: Row(
                                children: [
                                  Icon(Icons.share_outlined,
                                      color: semantic.brass, size: 18),
                                  const SizedBox(width: SpineSpacing.sm),
                                  Text(
                                    l10n?.shareShelf ?? 'Rafı Paylaş',
                                    style: SpineTypography.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          if (onDelete != null)
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_outline,
                                      color: scheme.error, size: 18),
                                  const SizedBox(width: SpineSpacing.sm),
                                  Text(
                                    l10n?.deleteShelfTitle ?? 'Rafı Sil',
                                    style: SpineTypography.bodySmall
                                        .copyWith(color: scheme.error),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: SpineSpacing.md),
                // Mini Shelf Strip (40px compact height prevents grid overflow on empty shelves)
                ClipRRect(
                  borderRadius: BorderRadius.circular(SpineRadius.thumbnail),
                  child: SizedBox(
                    height: ShelfStripVariant.compact.height,
                    child: bars != null && bars.isNotEmpty
                        ? ShelfStrip(
                            bars: bars,
                            variant: ShelfStripVariant.compact,
                          )
                        : const FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: 320,
                              child: ShelfStrip(
                                bars: [],
                                variant: ShelfStripVariant.empty,
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }

  Color _parseHex(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return const Color(0xFFC9963F);
    }
  }
}
