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
    background: Color(0xFF121214),
    border: Color(0xFF2A2A2E),
    text: Color(0xFFF4F4F5),
    muted: Color(0xFFA1A1AA),
    track: Color(0xFF2E2E33),
    accent: Color(0xFFFBBF24),
    greyDot: Color(0xFF71717A),
    isDark: true,
  );

  static const light = WidgetPalette(
    background: Color(0xFFFFFFFF),
    border: Color(0xFFE4E4E7),
    text: Color(0xFF18181B),
    muted: Color(0xFF52525B),
    track: Color(0xFFE4E4E7),
    accent: Color(0xFFD97706),
    greyDot: Color(0xFFA1A1AA),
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
