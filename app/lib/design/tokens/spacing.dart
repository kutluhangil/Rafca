/// Spacing and shape tokens aligned to Apple HIG 4/8pt grid.
abstract final class SpineSpacing {
  const SpineSpacing._();

  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const base = 16.0;
  static const lg = 20.0;
  static const xl = 28.0;
  static const xxl = 44.0;

  /// Outer page margin on mobile (Apple iPhone standard 16–20pt).
  static const pageMargin = 16.0;

  /// Minimum gap between two distinct content sections.
  static const sectionGap = 24.0;
}

/// Corner radii aligned to iOS 26 continuous squircle geometry.
abstract final class SpineRadius {
  const SpineRadius._();

  /// Inset grouped cards and containers (16–20pt iOS 26 standard).
  static const card = 18.0;

  /// Sheets and overlays — top corners only.
  static const sheet = 24.0;

  /// Buttons: 14pt Apple primary rounded-rect / capsule.
  static const button = 14.0;

  /// Chips and capsules are always fully rounded.
  static const chip = 999.0;

  /// Thumbnail of a spine crop or cover inside a row.
  static const thumbnail = 8.0;
}

/// Border widths.
abstract final class SpineBorders {
  const SpineBorders._();

  static const hairline = 0.75;

  /// The leading bar on a confidence badge.
  static const confidenceBar = 3.0;
}
