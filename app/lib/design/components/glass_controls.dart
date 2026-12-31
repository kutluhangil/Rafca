import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/typography.dart';
import 'liquid_glass.dart';

/// The one prominent action on a dark glass panel: a white capsule.
class GlassPrimaryButton extends StatelessWidget {
  const GlassPrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: ApplePressScale(
        enabled: onPressed != null,
        pressedScale: .97,
        onTap: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: onPressed == null ? .4 : 1),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: SpineTypography.bodyLarge.copyWith(
              color: const Color(0xFF1C1C1E),
              fontWeight: FontWeight.w600,
              fontVariations: const [FontVariation('wght', 600)],
            ),
          ),
        ),
      ),
    );
  }
}

/// Segmented control for use on dark glass.
class GlassSegments<T> extends StatelessWidget {
  const GlassSegments({
    required this.values,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  /// Value and localised label, in display order.
  final List<(T, String)> values;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final index = values.indexWhere((v) => v.$1 == selected);
    return Container(
      height: 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0x29FFFFFF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: context.motion(SpineMotion.resultRow),
            curve: context.motion.curve(SpineMotion.enter),
            alignment: Alignment(
              values.length < 2 ? 0 : index / (values.length - 1) * 2 - 1,
              0,
            ),
            child: FractionallySizedBox(
              widthFactor: 1 / values.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0x4DFFFFFF),
                  borderRadius: BorderRadius.circular(19),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (value, label) in values)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: value == selected,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(value),
                      child: Center(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SpineTypography.bodyMedium.copyWith(
                            color: Colors.white,
                            fontVariations: [
                              FontVariation('wght', value == selected ? 600 : 450),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
