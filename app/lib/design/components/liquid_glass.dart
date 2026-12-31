import 'dart:ui';

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/colors.dart';
import '../tokens/spacing.dart';

/// Instant pointer-down spring press scale (Apple WWDC Fluid Interfaces §1).
///
/// Responds on pointer-down (0ms wait) instead of waiting for click release,
/// giving buttons and cards genuine tactile iOS weight without Android ripples.
class ApplePressScale extends StatefulWidget {
  const ApplePressScale({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.pressedScale = 0.965,
    this.borderRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final double pressedScale;
  final BorderRadius? borderRadius;

  @override
  State<ApplePressScale> createState() => _ApplePressScaleState();
}

class _ApplePressScaleState extends State<ApplePressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled;
    final reduceMotion = context.motion.reduceMotion;

    Widget content = AnimatedScale(
      scale: (_pressed && !reduceMotion) ? widget.pressedScale : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: _pressed ? 0.86 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: widget.child,
      ),
    );

    if (widget.onTap != null && active) {
      content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: content,
      );
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: active ? (_) => _setPressed(true) : null,
      onPointerUp: active ? (_) => _setPressed(false) : null,
      onPointerCancel: active ? (_) => _setPressed(false) : null,
      child: content,
    );
  }
}

/// iOS 26 Liquid Glass floating surface for functional chrome (tab bars,
/// circular toolbar buttons, camera HUD pills).
///
/// Never used on content cards — strictly for floating interactive controls.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(SpineRadius.chip)),
    this.padding,
    this.clearOverMedia = false,
    this.blurSigma = 24.0,
    this.fill,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;

  /// True for controls floating over camera/photo media (`clear` variant).
  final bool clearOverMedia;

  final double blurSigma;

  /// Overrides the variant's own tint.
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final semantic = context.spineColors;
    final tint = fill ??
        (clearOverMedia ? const Color(0x88141416) : semantic.glassFill);
    final borderColor = clearOverMedia
        ? const Color(0x38FFFFFF)
        : semantic.glassBorder;
    final topGlow = clearOverMedia
        ? const Color(0x52FFFFFF)
        : semantic.topEdgeGlow;

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: semantic.glassShadow,
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tint,
              borderRadius: borderRadius,
              border: Border.all(color: borderColor, width: 0.75),
            ),
            child: Stack(
              children: [
                if (padding != null)
                  Padding(padding: padding!, child: child)
                else
                  child,
                Positioned(
                  top: 0,
                  left: 12,
                  right: 12,
                  height: 0.75,
                  child: IgnorePointer(
                    child: ColoredBox(color: topGlow),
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

/// Circular iOS 26 Liquid Glass icon button (44×44pt minimum hit target).
class LiquidGlassIconButton extends StatelessWidget {
  const LiquidGlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 44,
    this.iconSize = 20,
    this.color,
    this.clearOverMedia = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final Color? color;
  final bool clearOverMedia;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = color ?? (clearOverMedia ? Colors.white : scheme.onSurface);

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: ApplePressScale(
          onTap: onPressed,
          pressedScale: 0.92,
          child: LiquidGlassSurface(
            clearOverMedia: clearOverMedia,
            borderRadius: BorderRadius.circular(size / 2),
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: iconSize, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}
