import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';
import 'book_art.dart';
import 'book_cover.dart';
import 'glass_controls.dart';
import 'liquid_glass.dart';

/// The scanning panel: covers fan out as books are found, the latest one is
/// named, and one button takes the result further.
class ScanPanel extends StatelessWidget {
  const ScanPanel({
    required this.books,
    required this.title,
    this.subtitle,
    this.progress,
    this.actionLabel,
    this.onAction,
    this.rescanLabel,
    this.onRescan,
    super.key,
  });

  /// Found books, oldest first. The last few are shown.
  final List<BookArt> books;

  final String title;
  final String? subtitle;

  /// Between 0 and 1 while scanning; null once finished.
  final double? progress;

  final String? actionLabel;
  final VoidCallback? onAction;

  final String? rescanLabel;
  final VoidCallback? onRescan;

  static const _fanSize = 5;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final progress = this.progress;
    final actionLabel = this.actionLabel;
    final rescanLabel = this.rescanLabel;

    return LiquidGlassSurface(
      clearOverMedia: true,
      blurSigma: 28,
      borderRadius: BorderRadius.circular(34),
      padding: const EdgeInsets.all(20),
      child: AnimatedSize(
        duration: context.motion(SpineMotion.resultRow),
        curve: context.motion.curve(SpineMotion.enter),
        alignment: Alignment.bottomCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (books.isNotEmpty) ...[
              ExcludeSemantics(child: _buildFan(context)),
              const SizedBox(height: SpineSpacing.base),
            ],
            Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: SpineTypography.headlineSmall
                        .copyWith(color: Colors.white),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: SpineTypography.bodyMedium.copyWith(
                          color: Colors.white.withValues(alpha: .78),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (progress != null) ...[
              const SizedBox(height: SpineSpacing.base),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  color: Colors.white,
                  backgroundColor: const Color(0x40FFFFFF),
                ),
              ),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: SpineSpacing.base),
              Row(
                children: [
                  if (rescanLabel != null) ...[
                    LiquidGlassIconButton(
                      clearOverMedia: true,
                      size: 52,
                      icon: Icons.refresh_rounded,
                      tooltip: rescanLabel,
                      onPressed: onRescan,
                    ),
                    const SizedBox(width: SpineSpacing.md),
                  ],
                  Expanded(
                    child: GlassPrimaryButton(
                      label: actionLabel,
                      onPressed: onAction,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFan(BuildContext context) {
    final shown = books.sublist(math.max(0, books.length - _fanSize));
    final duration = context.motion(SpineMotion.resultRow);
    final curve = context.motion.curve(SpineMotion.enter);
    const width = 74.0;
    return SizedBox(
      height: width * 1.5 + 20,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          for (final (i, book) in shown.indexed)
            TweenAnimationBuilder<double>(
              key: ValueKey(book.id),
              // Position in the fan; a new cover rises into the middle first.
              tween: Tween(begin: 0, end: i - (shown.length - 1) / 2),
              duration: duration,
              curve: curve,
              builder: (context, slot, child) => Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.identity()
                  ..translateByDouble(slot * 42, slot.abs() * 4, 0, 1)
                  ..rotateZ(slot * .11),
                child: child,
              ),
              child: BookCover(art: book, width: width),
            ),
        ],
      ),
    );
  }
}
