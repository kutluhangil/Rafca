import 'package:flutter/material.dart';

import '../tokens/typography.dart';

/// What the design layer needs to draw a book: nothing about storage, nothing
/// about the network.
@immutable
class BookArt {
  const BookArt({
    required this.id,
    required this.title,
    required this.author,
    required this.color,
    this.cover,
    this.coverInk,
  });

  final String id;
  final String title;
  final String author;

  /// Dominant spine colour.
  final Color color;

  /// Cover image, or null when the cover has to be typeset.
  final ImageProvider? cover;

  /// Colour for setting title and author over [cover]. Null for publisher
  /// covers, which already carry their own lettering.
  final Color? coverInk;

  static const lightInk = Color(0xFFFFF8EA);
  static const darkInk = Color(0xFF1F1B17);

  /// Stable per-book number, so a spine keeps its look between launches.
  int get seed => seedFor(id);

  static int seedFor(String id) {
    var hash = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      hash = ((hash ^ (unit & 0xFF)) * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  /// Lettering colour with enough contrast on [color].
  Color get ink => color.computeLuminance() > 0.34
      ? darkInk
      : const Color(0xFFF6EEDD);

  /// Width of the spine at shelf scale 1.
  double get spineWidth => 27.0 + seed % 14;

  /// Height of the spine at shelf scale 1.
  double get spineHeight => 222.0 + (seed >> 5) % 56;
}

/// Parses `#RRGGBB`; an unreadable value picks a cloth colour from [seed].
Color spineColorFromHex(String? hex, {int seed = 0}) {
  final value = hex == null ? null : int.tryParse(hex.replaceAll('#', ''), radix: 16);
  if (value != null) return Color(0xFF000000 | value);
  const cloth = [
    Color(0xFF31475E),
    Color(0xFF8C4A34),
    Color(0xFF5C6B57),
    Color(0xFFD8C9AE),
    Color(0xFF6D2F3A),
    Color(0xFF3A3634),
  ];
  return cloth[seed % cloth.length];
}

/// Paints one book spine: cloth, bands, rotated lettering and rounded edges.
class BookSpinePainter extends CustomPainter {
  const BookSpinePainter(this.art, {this.highlighted = false});

  final BookArt art;

  /// Draws the detection outline used while scanning.
  final bool highlighted;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(size.width * .06));
    final seed = art.seed;
    final ink = art.ink;

    canvas.save();
    canvas.clipRRect(shape);
    canvas.drawRect(rect, Paint()..color = art.color);

    final line = Paint()..color = ink.withValues(alpha: .72);
    final h = size.height;
    switch ((seed >> 9) % 4) {
      case 0:
        for (final y in [.055, .075, .9, .92]) {
          canvas.drawRect(Rect.fromLTWH(0, h * y, size.width, h * .006), line);
        }
      case 1:
        canvas.drawRect(
          Rect.fromLTWH(0, h * .86, size.width, h * .14),
          Paint()..color = ink.withValues(alpha: .16),
        );
      case 2:
        canvas.drawCircle(
          Offset(size.width / 2, h * .92),
          size.width * .16,
          line,
        );
      default:
        canvas.drawRect(Rect.fromLTWH(0, h * .9, size.width, h * .008), line);
    }

    _paintLettering(canvas, size, ink);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0x59000000),
            Color(0x1FFFFFFF),
            Color(0x00FFFFFF),
            Color(0x4D000000),
          ],
          stops: [0, .22, .6, 1],
        ).createShader(rect),
    );
    canvas.restore();

    if (highlighted) {
      canvas.drawRRect(
        shape.deflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.white,
      );
    }
  }

  void _paintLettering(Canvas canvas, Size size, Color ink) {
    final serif = art.seed.isEven;
    final title = TextPainter(
      text: TextSpan(
        text: art.title,
        style: TextStyle(
          fontFamily: serif ? SpineTypography.literata : SpineTypography.inter,
          fontVariations: [FontVariation('wght', serif ? 600 : 650)],
          fontSize: size.width * .42,
          height: 1,
          color: ink,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: size.height * .72);
    canvas.save();
    canvas.translate(size.width / 2, size.height * .105);
    canvas.rotate(1.5707963);
    title.paint(canvas, Offset(0, -title.height / 2));
    canvas.restore();
    title.dispose();
  }

  @override
  bool shouldRepaint(BookSpinePainter old) =>
      old.art.id != art.id ||
      old.art.title != art.title ||
      old.art.color != art.color ||
      old.highlighted != highlighted;
}
