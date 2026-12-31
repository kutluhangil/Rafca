import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import 'book_art.dart';
import 'book_cover.dart';

/// A book as a solid object: cover, spine, page block and back, turned by the
/// reader's finger. Releasing it lets it settle back to its resting angle.
class Book3D extends StatefulWidget {
  const Book3D({required this.art, required this.width, super.key});

  final BookArt art;
  final double width;

  @override
  State<Book3D> createState() => _Book3DState();
}

class _Book3DState extends State<Book3D> with SingleTickerProviderStateMixin {
  static const _restYaw = -.52;
  static const _shelfYaw = -1.35;

  late final AnimationController _yaw = AnimationController.unbounded(
    vsync: this,
    value: _shelfYaw,
  );
  bool _entered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entered) return;
    _entered = true;
    if (context.motion.reduceMotion) {
      _yaw.value = _restYaw;
    } else {
      _settle();
    }
  }

  void _settle() {
    // Unwind whole turns first so a spun book takes the short way home.
    _yaw.value = _yaw.value.remainder(2 * math.pi);
    _yaw.animateTo(
      _restYaw,
      duration: context.motion(SpineMotion.ceiling),
      curve: context.motion.curve(SpineMotion.enter),
    );
  }

  @override
  void dispose() {
    _yaw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w * 1.5;
    final d = w * .17;
    final cover = BookCover(art: widget.art, width: w, shadow: false);
    final spine = CustomPaint(
      size: Size(d, h),
      painter: BookSpinePainter(widget.art),
    );
    final pages = CustomPaint(size: Size(d, h), painter: const _PagesPainter());
    final back = ColoredBox(
      color: widget.art.color,
      child: SizedBox(width: w, height: h),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => _yaw.stop(),
      onHorizontalDragUpdate: (details) =>
          _yaw.value -= details.delta.dx * .011,
      onHorizontalDragEnd: (_) => _settle(),
      onHorizontalDragCancel: _settle,
      child: SizedBox(
        width: w * 1.3,
        height: h * 1.12,
        child: AnimatedBuilder(
          animation: _yaw,
          builder: (context, _) {
            final yaw = _yaw.value;
            return Stack(
              alignment: Alignment.center,
              children: [
                _GroundShadow(width: w * (.7 + .3 * math.cos(yaw).abs()), offset: h * .5),
                _face(back, yaw, 0, d / 2, math.pi),
                _face(spine, yaw, -w / 2, 0, math.pi / 2),
                _face(pages, yaw, w / 2, 0, -math.pi / 2),
                _face(cover, yaw, 0, -d / 2, 0),
              ].nonNulls.toList(),
            );
          },
        ),
      ),
    );
  }

  /// One side of the box, or null when it faces away from the viewer.
  ///
  /// [x] and [z] are the face centre and [turn] its own rotation. Positive z
  /// points away from the viewer, as Flutter's perspective entry defines it.
  Widget? _face(Widget child, double yaw, double x, double z, double turn) {
    final viewerDistance = widget.width * 5;
    final angle = yaw + turn;
    final normalX = -math.sin(angle);
    final normalZ = -math.cos(angle);
    final centerX = x * math.cos(yaw) + z * math.sin(yaw);
    final centerZ = -x * math.sin(yaw) + z * math.cos(yaw);
    final facing =
        normalX * -centerX + normalZ * (-viewerDistance - centerZ);
    if (facing <= 0) return null;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 1 / viewerDistance)
      ..rotateY(yaw)
      ..translateByDouble(x, 0, z, 1)
      ..rotateY(turn);
    final shade = (1 - math.cos(angle).abs()) * .34;

    return Transform(
      alignment: Alignment.center,
      transform: matrix,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: shade)),
        child: child,
      ),
    );
  }
}

class _GroundShadow extends StatelessWidget {
  const _GroundShadow({required this.width, required this.offset});

  final double width;
  final double offset;

  @override
  Widget build(BuildContext context) => Transform.translate(
        offset: Offset(0, offset),
        child: Container(
          width: width,
          height: width * .05,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.all(Radius.elliptical(width, width * .05)),
            boxShadow: [
              BoxShadow(
                color: const Color(0x8C000000),
                blurRadius: width * .13,
                spreadRadius: width * .02,
              ),
            ],
          ),
        ),
      );
}

class _PagesPainter extends CustomPainter {
  const _PagesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEFE8D8));
    final line = Paint()
      ..color = const Color(0x2E78644A)
      ..strokeWidth = .6;
    for (var x = 1.5; x < size.width; x += 2.2) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
  }

  @override
  bool shouldRepaint(_PagesPainter old) => false;
}
