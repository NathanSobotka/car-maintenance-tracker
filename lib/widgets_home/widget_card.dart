import 'package:material_ui/material_ui.dart';

import '../ui/theme/app_theme.dart';
import 'widget_look.dart';

/// The card behind a widget, in one of the five styles (DESIGN.md, "Widget
/// appearance styles"). On the phone this is drawn once as a picture; nothing
/// here blurs the wallpaper, because an Android widget cannot. Frosted and
/// Liquid glass are drawn imitations.
class WidgetCard extends StatelessWidget {
  const WidgetCard({
    super.key,
    required this.look,
    required this.width,
    required this.height,
    required this.child,
  });

  final WidgetLook look;
  final double width;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    final r = BorderRadius.circular(look.radius);
    final rim = p.isDark ? WidgetColors.glassRim : p.border;
    Widget bg;
    switch (look.style) {
      case WidgetCardStyle.opaque:
        bg = DecoratedBox(
          decoration: BoxDecoration(color: p.background, border: Border.all(color: p.border), borderRadius: r),
        );
      case WidgetCardStyle.translucent:
        bg = DecoratedBox(
          decoration: BoxDecoration(
            color: p.background.withValues(alpha: look.fill),
            border: Border.all(color: rim),
            borderRadius: r,
          ),
        );
      case WidgetCardStyle.frosted:
        // A soft tinted gradient standing in for a blurred backdrop.
        bg = DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                p.background.withValues(alpha: 0.55),
                p.background.withValues(alpha: 0.30),
              ],
            ),
            border: Border.all(color: p.isDark ? WidgetColors.frostRim : p.border),
            borderRadius: r,
          ),
        );
      case WidgetCardStyle.liquid:
        bg = CustomPaint(painter: _LiquidPainter(look.radius, look.fill, p.isDark, look.tint));
      case WidgetCardStyle.clear:
        bg = const SizedBox.shrink();
    }
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: look.style == WidgetCardStyle.clear ? BorderRadius.zero : r,
        child: Stack(
          fit: StackFit.expand,
          children: [bg, child],
        ),
      ),
    );
  }
}

/// Clear glass: a low fill, a rim brighter at the top left, a soft inner
/// glow and a faint shine across the top third.
class _LiquidPainter extends CustomPainter {
  _LiquidPainter(this.radius, this.fill, this.dark, this.tint);

  final double radius;
  final double fill;
  final bool dark;
  final Color? tint;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final base = tint ?? (dark ? WidgetColors.glassWhite : WidgetColors.glassBlack);
    canvas.drawRRect(rrect, Paint()..color = base.withValues(alpha: tint != null || dark ? fill : fill * 0.35));
    // Shine over the top third.
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.34),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [WidgetColors.shineTop, WidgetColors.shineEnd],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.34)),
    );
    // Soft inner glow along the edge.
    canvas.drawRRect(
      rrect.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..color = WidgetColors.innerGlow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.restore();
    // Rim, brighter at the top left.
    canvas.drawRRect(
      rrect.deflate(0.75),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [WidgetColors.rimBright, WidgetColors.rimFaint],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_LiquidPainter old) =>
      old.radius != radius || old.fill != fill || old.dark != dark || old.tint != tint;
}
