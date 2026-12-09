import 'package:material_ui/material_ui.dart';

/// The five card looks from DESIGN.md, "Widget appearance styles".
enum WidgetCardStyle {
  opaque('Opaque'),
  translucent('Translucent'),
  frosted('Frosted'),
  liquid('Liquid glass'),
  clear('Clear');

  const WidgetCardStyle(this.label);
  final String label;
}

/// Colors for the home screen widgets (DESIGN.md, "Theme values" under
/// Widgets). They are their own palette, not the app's, because a widget is
/// drawn on its own and can be dark while the app is light.
class WidgetPalette {
  const WidgetPalette({
    required this.background,
    required this.border,
    required this.text,
    required this.muted,
    required this.track,
    required this.accent,
    required this.greyDot,
    required this.isDark,
  });

  final Color background;
  final Color border;
  final Color text;
  final Color muted;
  final Color track;
  final Color accent;
  final Color greyDot;
  final bool isDark;

  static const dark = WidgetPalette(
    background: Color(0xFF2B2118),
    border: Color(0xFF4D3F30),
    text: Color(0xFFF7F3E3),
    muted: Color(0xFFB3B6B7),
    track: Color(0xFF4D3F30),
    accent: Color(0xFFE0A93B),
    greyDot: Color(0xFF7A6E60),
    isDark: true,
  );

  static const light = WidgetPalette(
    background: Color(0xFFFFFDF7),
    border: Color(0xFFE3DAC3),
    text: Color(0xFF2B2118),
    muted: Color(0xFF65563F),
    track: Color(0xFFE3DAC3),
    accent: Color(0xFF9A7236),
    greyDot: Color(0xFFB3B6B7),
    isDark: false,
  );
}

/// How one widget looks: its card style and options. Stored per widget.
class WidgetLook {
  const WidgetLook({
    this.style = WidgetCardStyle.opaque,
    this.dark = true,
    this.opacity,
    this.radius = 28,
  });

  final WidgetCardStyle style;

  /// The dark or light theme. "Follow the phone" is resolved before this.
  final bool dark;

  /// Fill opacity where the style allows it. Null uses the style's default.
  final double? opacity;

  /// 20, 28 (default) or 36.
  final double radius;

  WidgetPalette get palette => dark ? WidgetPalette.dark : WidgetPalette.light;

  /// Translucent 55 to 85 percent (default 78), Liquid glass 12 to 30
  /// (default 18). The others ignore it.
  double get fill => switch (style) {
    WidgetCardStyle.translucent => (opacity ?? 0.78).clamp(0.55, 0.85),
    WidgetCardStyle.liquid => (opacity ?? 0.18).clamp(0.12, 0.30),
    _ => 1,
  };

  WidgetLook copyWith({
    WidgetCardStyle? style,
    bool? dark,
    double? opacity,
    double? radius,
  }) => WidgetLook(
    style: style ?? this.style,
    dark: dark ?? this.dark,
    opacity: opacity ?? this.opacity,
    radius: radius ?? this.radius,
  );
}
