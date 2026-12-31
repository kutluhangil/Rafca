import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'book_art.dart';

/// The reader's shelf, filling its box: a rendered oak bookcase with the given
/// books standing on it. Longer collections continue sideways, one screen-wide
/// bay at a time, and only visible bays are built.
class ShelfScene extends StatelessWidget {
  const ShelfScene({
    required this.books,
    this.highlighted = const {},
    this.onTapBook,
    super.key,
  });

  final List<BookArt> books;

  /// Ids outlined as detected.
  final Set<String> highlighted;

  final ValueChanged<BookArt>? onTapBook;

  static const _asset = AssetImage('assets/shelf/empty_shelf.webp');

  /// Logical size of the rendered bookcase, and where its boards sit in it.
  static const _sceneSize = Size(600, 844);
  static const _middleBoard = 501.7;
  static const _lowerBoard = 856.3;
  static const _upperBoard = 143.8;
  static const _boards = [_middleBoard, _lowerBoard, _upperBoard];
  static const _margin = 8.0;
  static const _gap = 1.4;

  /// Splits [books] into bays of up to three rows that fit [width].
  static List<List<List<BookArt>>> layoutBays(
    List<BookArt> books,
    double width,
    double scale,
  ) {
    final available = width - _margin * 2;
    final rows = <List<BookArt>>[];
    var used = double.infinity;
    for (final book in books) {
      final w = book.spineWidth * scale + _gap;
      if (used + w > available) {
        rows.add([]);
        used = 0;
      }
      rows.last.add(book);
      used += w;
    }
    return [
      for (var i = 0; i < rows.length; i += _boards.length)
        rows.sublist(i, math.min(i + _boards.length, rows.length)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final scale = math.max(
          size.height / _sceneSize.height,
          size.width / _sceneSize.width,
        );
        final bays = layoutBays(books, size.width, scale);
        final dark = Theme.of(context).brightness == Brightness.dark;

        return Stack(
          fit: StackFit.expand,
          children: [
            ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              physics: bays.length < 2
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
              itemExtent: size.width,
              itemCount: math.max(1, bays.length),
              itemBuilder: (context, index) => RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.hardEdge,
                  children: [
                    // Alternate bays are mirrored so the boards join up.
                    Transform.flip(
                      flipX: index.isOdd,
                      child: const Image(
                        image: _asset,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        excludeFromSemantics: true,
                      ),
                    ),
                    if (bays.isNotEmpty)
                      for (final (i, row) in bays[index].indexed)
                        _buildRow(
                          row,
                          board: _boards[i] * scale,
                          scale: scale,
                          center: books.length == row.length,
                        ),
                  ],
                ),
              ),
            ),
            if (dark)
              const IgnorePointer(child: ColoredBox(color: Color(0x73000000))),
          ],
        );
      },
    );
  }

  Widget _buildRow(
    List<BookArt> row, {
    required double board,
    required double scale,
    required bool center,
  }) {
    const headroom = 330.0;
    return Positioned(
      left: _margin,
      right: _margin,
      top: board - headroom * scale,
      height: headroom * scale,
      child: Row(
        mainAxisAlignment:
            center ? MainAxisAlignment.center : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final book in row)
            Padding(
              padding: const EdgeInsets.only(right: _gap),
              child: _Spine(
                art: book,
                scale: scale,
                highlighted: highlighted.contains(book.id),
                onTap: onTapBook == null ? null : () => onTapBook!(book),
              ),
            ),
        ],
      ),
    );
  }
}

class _Spine extends StatelessWidget {
  const _Spine({
    required this.art,
    required this.scale,
    required this.highlighted,
    this.onTap,
  });

  final BookArt art;
  final double scale;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: '${art.title}, ${art.author}',
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Color(0x4D1E120A),
                blurRadius: 7,
                offset: Offset(3, 1),
              ),
            ],
          ),
          child: CustomPaint(
            size: Size(art.spineWidth * scale, art.spineHeight * scale),
            painter: BookSpinePainter(art, highlighted: highlighted),
          ),
        ),
      ),
    );
  }
}
