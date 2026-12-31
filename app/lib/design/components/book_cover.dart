import 'package:flutter/material.dart';

import '../tokens/typography.dart';
import 'book_art.dart';

/// A front cover at 2:3. Shows the cover image when there is one and typesets
/// a cover from the spine colour when there is not, so a book never appears as
/// an empty grey box.
class BookCover extends StatelessWidget {
  const BookCover({
    required this.art,
    required this.width,
    this.radius,
    this.shadow = true,
    super.key,
  });

  final BookArt art;
  final double width;
  final double? radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final corner = BorderRadius.circular(radius ?? width * .035);
    final image = art.cover;
    final typeset = _TypesetCover(art: art, width: width);
    final pixels = (width * MediaQuery.devicePixelRatioOf(context)).round();

    return Semantics(
      image: true,
      label: '${art.title}, ${art.author}',
      child: ExcludeSemantics(
        child: Container(
          width: width,
          height: width * 1.5,
          decoration: BoxDecoration(
            borderRadius: corner,
            boxShadow: shadow
                ? [
                    BoxShadow(
                      color: const Color(0x40000000),
                      blurRadius: width * .09,
                      offset: Offset(0, width * .045),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: corner,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (image == null)
                  typeset
                else
                  Image(
                    image: ResizeImage(image, width: pixels < 1 ? 1 : pixels),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => typeset,
                  ),
                if (art.coverInk case final ink? when image != null)
                  _CoverLettering(art: art, ink: ink, width: width),
                const _Hinge(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The soft groove and sheen near the spine side of a real cover.
class _Hinge extends StatelessWidget {
  const _Hinge();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0x33000000),
              Color(0x2EFFFFFF),
              Color(0x1F000000),
              Color(0x00000000),
            ],
            stops: [0, .025, .055, .11],
          ),
        ),
      );
}

/// Title and author over commissioned artwork that was painted without text.
class _CoverLettering extends StatelessWidget {
  const _CoverLettering({
    required this.art,
    required this.ink,
    required this.width,
  });

  final BookArt art;
  final Color ink;
  final double width;

  @override
  Widget build(BuildContext context) {
    final serif = art.seed.isEven;
    final shadows = [
      if (ink == BookArt.lightInk)
        const Shadow(color: Color(0x73000000), blurRadius: 10),
    ];
    return MediaQuery.withNoTextScaling(
      child: Padding(
        padding: EdgeInsets.fromLTRB(width * .1, width * .12, width * .08, width * .09),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              art.title,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily:
                    serif ? SpineTypography.literata : SpineTypography.inter,
                fontVariations: [FontVariation('wght', serif ? 650 : 750)],
                fontSize: width * .128,
                height: 1.04,
                letterSpacing: -width * .003,
                color: ink,
                shadows: shadows,
              ),
            ),
            const Spacer(),
            Text(
              art.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: SpineTypography.inter,
                fontVariations: const [FontVariation('wght', 600)],
                fontSize: width * .058,
                color: ink,
                shadows: shadows,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fully typographic cover in one of three layouts, chosen per book.
class _TypesetCover extends StatelessWidget {
  const _TypesetCover({required this.art, required this.width});

  final BookArt art;
  final double width;

  @override
  Widget build(BuildContext context) {
    final ink = art.ink;
    final layout = (art.seed >> 3) % 3;
    final serif = art.seed.isEven;
    final centered = layout == 1;
    final title = Text(
      art.title,
      maxLines: 5,
      overflow: TextOverflow.ellipsis,
      textAlign: centered ? TextAlign.center : TextAlign.start,
      style: TextStyle(
        fontFamily: serif ? SpineTypography.literata : SpineTypography.inter,
        fontVariations: [FontVariation('wght', serif ? 600 : 750)],
        fontSize: width * (centered ? .12 : .135),
        height: 1.08,
        letterSpacing: -width * .003,
        color: ink,
      ),
    );
    final author = Text(
      art.author,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: centered ? TextAlign.center : TextAlign.start,
      style: TextStyle(
        fontFamily: SpineTypography.inter,
        fontVariations: const [FontVariation('wght', 550)],
        fontSize: width * .062,
        height: 1.2,
        color: ink.withValues(alpha: .82),
      ),
    );

    return MediaQuery.withNoTextScaling(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(art.color, Colors.white, .1)!,
              Color.lerp(art.color, Colors.black, .16)!,
            ],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(width * .1),
          child: Column(
            crossAxisAlignment: centered
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: switch (layout) {
              0 => [title, const Spacer(), author],
              1 => [
                  const Spacer(),
                  title,
                  Container(
                    margin: EdgeInsets.symmetric(vertical: width * .06),
                    width: width * .18,
                    height: width * .008,
                    color: ink.withValues(alpha: .6),
                  ),
                  author,
                  const Spacer(),
                ],
              _ => [author, const Spacer(), title],
            },
          ),
        ),
      ),
    );
  }
}
