import 'package:flutter/material.dart';

import '../../../design/components/liquid_glass.dart';
import '../../../design/motion/motion.dart';

/// Iconic Apple iPhone Camera shutter button with leveling gating.
class ShutterButton extends StatelessWidget {
  const ShutterButton({
    super.key,
    required this.canShoot,
    required this.onPressed,
    this.size = 76.0,
    this.semanticLabel,
  });

  final bool canShoot;
  final VoidCallback? onPressed;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final motion = context.motion;

    return Semantics(
      button: true,
      enabled: canShoot,
      label: semanticLabel ?? 'Tara',
      child: AnimatedOpacity(
        duration: motion(SpineMotion.stateChange),
        opacity: canShoot ? 1.0 : 0.35,
        child: ApplePressScale(
          enabled: canShoot && onPressed != null,
          pressedScale: 0.90,
          onTap: canShoot ? onPressed : null,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x42000000),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(4),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
