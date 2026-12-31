import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../design/components/book_cover.dart';
import '../../../design/components/liquid_glass.dart';
import '../../../design/motion/motion.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../data/library_repository.dart';
import '../models/library_models.dart';
import '../widgets/book_glass_panel.dart';

/// Browsing by cover. The screen takes on the colour of the book in front, and
/// a strip of spines below shows and sets the position in the shelf.
class BrowseScreen extends ConsumerStatefulWidget {
  const BrowseScreen({super.key});

  @override
  ConsumerState<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends ConsumerState<BrowseScreen>
    with SingleTickerProviderStateMixin {
  /// Position in the list; fractional while a cover is between two slots.
  late final _position = AnimationController.unbounded(vsync: this);
  int _index = 0;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _position.addListener(_onMove);
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _onMove() {
    if (_count == 0) return;
    final index = _position.value.round().clamp(0, _count - 1);
    if (index == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = index);
  }

  void _goTo(num target) {
    final motion = context.motion;
    _position.animateTo(
      target.clamp(0, math.max(0, _count - 1)).roundToDouble(),
      duration: motion(SpineMotion.captureHero),
      curve: motion.curve(SpineMotion.enter),
    );
  }

  /// Pulls the ground towards a mid-dark tone so white text stays readable on
  /// pale and vivid spines alike.
  static Color _ground(Color color, double lightness) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness(lightness)
        .withSaturation(math.min(hsl.saturation, .55))
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final shelfId = ref.watch(selectedShelfProvider);
    final books = ref
            .watch(
              libraryBooksProvider((
                shelfId: shelfId,
                statusFilter: null,
                onLoanFilter: null,
                sortOption: BookSortOption.addedAtDesc,
                search: '',
              )),
            )
            .value ??
        const <LibraryBook>[];
    _count = books.length;
    final book = books.isEmpty ? null : books[_index.clamp(0, _count - 1)];
    final color = book?.art.color ?? const Color(0xFF3A3A3C);
    final padding = MediaQuery.paddingOf(context);

    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      body: AnimatedContainer(
        duration: context.motion(SpineMotion.ceiling),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_ground(color, .42), _ground(color, .16)],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            top: padding.top + SpineSpacing.sm,
            bottom: math.max(padding.bottom, SpineSpacing.base),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: SpineSpacing.base),
                child: Row(
                  children: [
                    LiquidGlassIconButton(
                      clearOverMedia: true,
                      icon: Icons.arrow_back_ios_new_rounded,
                      tooltip:
                          MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    if (book != null)
                      Text(
                        '${_index + 1} / $_count',
                        style: SpineTypography.bodyMedium
                            .copyWith(color: Colors.white),
                      ),
                    const SizedBox(width: SpineSpacing.sm),
                  ],
                ),
              ),
              if (book == null)
                Expanded(
                  child: Center(
                    child: Text(
                      l10n.emptyShelfTitle,
                      style: SpineTypography.bodyLarge
                          .copyWith(color: Colors.white),
                    ),
                  ),
                )
              else ...[
                Expanded(child: _buildCovers(books)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      children: [
                        BookHeading(book: book, centered: true),
                        const SizedBox(height: SpineSpacing.lg),
                        _SpineStrip(
                          books: books,
                          index: _index,
                          onSelect: _goTo,
                        ),
                        const SizedBox(height: SpineSpacing.lg),
                        BookStatusControls(book: book),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCovers(List<LibraryBook> books) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(
          constraints.maxWidth * .63,
          (constraints.maxHeight - 56) / 1.5,
        );
        final step = width * .58;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) => _position.stop(),
          onHorizontalDragUpdate: (details) => _position.value =
              (_position.value - details.delta.dx / step).clamp(-.4, _count - .6),
          onHorizontalDragEnd: (details) => _goTo(
            _position.value - (details.primaryVelocity ?? 0) / step * .16,
          ),
          onHorizontalDragCancel: () => _goTo(_position.value),
          child: AnimatedBuilder(
            animation: _position,
            builder: (context, _) {
              final position = _position.value;
              final visible = [
                for (var i = (position - 4).floor(); i <= position + 4; i++)
                  if (i >= 0 && i < books.length) i,
              ]..sort(
                  (a, b) => (b - position).abs().compareTo((a - position).abs()),
                );
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  for (final i in visible)
                    _place(books[i], i, i - position, width, step),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _place(
    LibraryBook book,
    int index,
    double distance,
    double width,
    double step,
  ) {
    // The first step turns a cover aside; further steps only shift it.
    final turn = distance.clamp(-1.0, 1.0);
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, .0011)
      ..translateByDouble(
        turn * step + (distance - turn) * width * .26,
        0,
        turn.abs() * width * .7,
        1,
      )
      ..rotateY(turn * .98);
    final isFront = distance.abs() < .5;

    return Transform(
      key: ValueKey(book.id),
      alignment: Alignment.center,
      transform: matrix,
      child: GestureDetector(
        onTap: () => isFront
            ? context.push(
                '${Routes.bookDetail}?id=${Uri.encodeQueryComponent(book.id)}',
              )
            : _goTo(index),
        child: BookCover(art: book.art, width: width),
      ),
    );
  }
}

/// One bar per book, in its own colour. Tap or drag to move through the shelf.
class _SpineStrip extends StatelessWidget {
  const _SpineStrip({
    required this.books,
    required this.index,
    required this.onSelect,
  });

  final List<LibraryBook> books;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(constraints.maxWidth, books.length * 26.0);
        void select(double x) => onSelect(
              (x / width * books.length).floor().clamp(0, books.length - 1),
            );
        return Semantics(
          slider: true,
          value: '${index + 1} / ${books.length}',
          increasedValue: '${math.min(index + 2, books.length)}',
          decreasedValue: '${math.max(index, 1)}',
          onIncrease: () => onSelect(math.min(index + 1, books.length - 1)),
          onDecrease: () => onSelect(math.max(index - 1, 0)),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => select(details.localPosition.dx),
            onHorizontalDragUpdate: (details) =>
                select(details.localPosition.dx),
            child: CustomPaint(
              size: Size(width, 48),
              painter: _SpineStripPainter(books, index),
            ),
          ),
        );
      },
    );
  }
}

class _SpineStripPainter extends CustomPainter {
  const _SpineStripPainter(this.books, this.index);

  final List<LibraryBook> books;
  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / books.length;
    final gap = slot > 6 ? 2.0 : 0.0;
    for (final (i, book) in books.indexed) {
      final art = book.art;
      final current = i == index;
      final height = current
          ? size.height
          : size.height * (.56 + (art.seed >> 4) % 18 / 100);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          i * slot + gap / 2,
          size.height - height,
          math.max(slot - gap, 1),
          height,
        ),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, Paint()..color = art.color);
      canvas.drawRRect(
        rect.deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = current ? 1.5 : .6
          ..color = Colors.white.withValues(alpha: current ? .95 : .3),
      );
    }
  }

  @override
  bool shouldRepaint(_SpineStripPainter old) =>
      old.index != index || old.books != books;
}
