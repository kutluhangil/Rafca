import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/colors.dart';
import '../tokens/spacing.dart';
import 'confidence_badge.dart';
import 'liquid_glass.dart';
import 'mono_label.dart';

/// One book card in Apple iOS 26 style: opaque white/dark grouped surface,
/// crisp typography, rounded spine/cover crop, and inline confidence status.
class BookCard extends StatelessWidget {
  const BookCard({
    required this.title,
    required this.level,
    required this.levelLabel,
    this.author,
    this.crop,
    this.footer,
    this.trailingFooter,
    this.onTap,
    this.onMore,
    this.moreTooltip,
    this.titleIsPlaceholder = false,
    super.key,
  });

  final String title;
  final ConfidenceLevel level;
  final String levelLabel;
  final String? author;
  final Widget? crop;
  final String? footer;
  final Widget? trailingFooter;
  final VoidCallback? onTap;
  final VoidCallback? onMore;
  final String? moreTooltip;
  final bool titleIsPlaceholder;

  @override
  Widget build(BuildContext context) {
    assert(
      onMore == null || moreTooltip != null,
      'An overflow control needs an accessible name.',
    );

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.spineColors;
    final isLight = theme.brightness == Brightness.light;
    final radius = BorderRadius.circular(SpineRadius.card);

    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: radius,
        border: Border.all(
          color: colors.hairline.withValues(alpha: isLight ? 0.55 : 0.7),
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
      child: ClipRRect(
        borderRadius: radius,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: SpineBorders.confidenceBar,
                color: level.color(context),
              ),
              if (crop != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SpineSpacing.md,
                    SpineSpacing.md,
                    0,
                    SpineSpacing.md,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(SpineRadius.thumbnail),
                    child: SizedBox(width: _cropWidth, child: crop),
                  ),
                )
              else
                const SizedBox(width: SpineSpacing.xs),
              Expanded(
                child: _Details(card: this, theme: theme),
              ),
            ],
          ),
        ),
      ),
    );

    if (onTap == null) return card;

    return Semantics(
      button: true,
      label: title,
      child: ApplePressScale(
        pressedScale: 0.985,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            splashFactory: NoSplash.splashFactory,
            highlightColor: scheme.onSurface.withValues(alpha: 0.04),
            child: card,
          ),
        ),
      ),
    );
  }

  static const _cropWidth = 72.0;
}

class _Details extends StatelessWidget {
  const _Details({required this.card, required this.theme});

  final BookCard card;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final scheme = theme.colorScheme;
    final colors = context.spineColors;

    final titleStyle = theme.textTheme.titleMedium!.copyWith(
      color: card.titleIsPlaceholder
          ? scheme.onSurface.withValues(alpha: 0.65)
          : scheme.onSurface,
      fontStyle: card.titleIsPlaceholder ? FontStyle.italic : FontStyle.normal,
      fontWeight: FontWeight.w600,
      height: 1.2,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SpineSpacing.base,
        SpineSpacing.md,
        SpineSpacing.md,
        SpineSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: ConfidenceBadge(
                        level: card.level,
                        label: card.levelLabel,
                      ),
                    ),
                    if (card.onMore != null)
                      _MoreButton(
                        onPressed: card.onMore!,
                        tooltip: card.moreTooltip!,
                      ),
                  ],
                ),
                const SizedBox(height: SpineSpacing.xs),
                Text(
                  card.title,
                  style: titleStyle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (card.author != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    card.author!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (card.footer != null || card.trailingFooter != null) ...[
            const SizedBox(height: SpineSpacing.sm),
            Container(
              margin: const EdgeInsets.only(bottom: SpineSpacing.xs),
              height: SpineBorders.hairline,
              color: colors.hairline.withValues(alpha: 0.6),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (card.footer != null)
                  Expanded(
                    child: MonoLabel(
                      card.footer!,
                      style: MonoLabelStyle.data,
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  const Spacer(),
                if (card.trailingFooter != null) card.trailingFooter!,
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.onPressed, required this.tooltip});

  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 32),
      visualDensity: VisualDensity.compact,
      iconSize: 18,
      icon: Icon(Icons.more_horiz, color: scheme.onSurfaceVariant),
      style: ButtonStyle(
        animationDuration: context.motion(SpineMotion.stateChange),
      ),
    );
  }
}
