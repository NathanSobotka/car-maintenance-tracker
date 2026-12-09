import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../ui/theme/app_theme.dart';
import 'widget_look.dart';

/// Colors, text styles and shapes the widgets in `docs/WIDGETS.md` share.
class WK {
  WK(this.look) : p = look.palette;

  final WidgetLook look;
  final WidgetPalette p;

  Color get good => p.isDark ? const Color(0xFFA9D18E) : const Color(0xFF3C5A24);
  Color get bad => p.isDark ? const Color(0xFFF2A58F) : const Color(0xFF6F1A07);

  /// The route, trip and map pin color: Camel on dark, Molten Lava on light.
  Color get route => p.isDark ? const Color(0xFFAF9164) : const Color(0xFF6F1A07);
  Color get goal => p.isDark ? const Color(0xFFD9C197) : const Color(0xFF4F3A1E);

  Color status(VehicleStatus s) => switch (s) {
    VehicleStatus.allCaughtUp => good,
    VehicleStatus.dueSoon => p.accent,
    VehicleStatus.overdue => bad,
  };

  /// Text. Clear has no card, so its text gets a soft shadow to stay readable.
  TextStyle t(double size, FontWeight w, {Color? color, double? ls, double? lh}) =>
      TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: w,
        color: color ?? p.text,
        letterSpacing: ls,
        height: lh,
        decoration: TextDecoration.none,
        shadows: look.style == WidgetCardStyle.clear
            ? const [Shadow(color: Color(0xA6000000), blurRadius: 4, offset: Offset(0, 1))]
            : null,
      );

  TextStyle muted(double size, [FontWeight w = FontWeight.w400]) =>
      t(size, w, color: p.muted);
}

/// A ring that starts at the top and runs clockwise.
class RingPainter extends CustomPainter {
  const RingPainter({
    required this.track,
    required this.color,
    required this.stroke,
    required this.fraction,
  });

  final Color track;
  final Color color;
  final double stroke;
  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: r);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, base..color = track);
    final f = fraction.clamp(0.0, 1.0);
    if (f > 0) {
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * f, false, base..color = color);
    }
  }

  @override
  bool shouldRepaint(RingPainter old) =>
      old.fraction != fraction || old.color != color || old.track != track || old.stroke != stroke;
}

/// The half circle gauge of the Oil gauge widget: a 130 by 80 box, radius 55,
/// centered at (65, 70). Progress runs clockwise from the left end.
class GaugePainter extends CustomPainter {
  const GaugePainter({required this.track, required this.color, required this.fraction});

  final Color track;
  final Color color;
  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: const Offset(65, 70), radius: 55);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, paint..color = track);
    final f = fraction.clamp(0.0, 1.0);
    if (f > 0) canvas.drawArc(rect, math.pi, math.pi * f, false, paint..color = color);
  }

  @override
  bool shouldRepaint(GaugePainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}

Paint iconPaint(Color c, {double width = 2}) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = c;

/// The four icons of Quick actions and the shield of the recall widgets.
enum WidgetIcon { plus, gauge, pin, shield }

class WidgetIconView extends StatelessWidget {
  const WidgetIconView(this.icon, {super.key, required this.color, this.size = 18});

  final WidgetIcon icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _Icon(icon, color),
    ),
  );
}

class _Icon extends CustomPainter {
  const _Icon(this.icon, this.color);

  final WidgetIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final p = iconPaint(color);
    switch (icon) {
      case WidgetIcon.plus:
        canvas.drawPath(Path()..moveTo(12, 5)..lineTo(12, 19)..moveTo(5, 12)..lineTo(19, 12), p);
      case WidgetIcon.gauge:
        canvas.drawArc(Rect.fromCircle(center: const Offset(12, 16), radius: 8), math.pi, math.pi, false, p);
        canvas.drawPath(Path()..moveTo(12, 16)..lineTo(16, 11), p);
      case WidgetIcon.pin:
        canvas.drawPath(
          Path()
            ..moveTo(12, 21)
            ..cubicTo(12, 21, 6, 15.7, 6, 11)
            ..arcToPoint(const Offset(18, 11), radius: const Radius.circular(6))
            ..cubicTo(18, 15.7, 12, 21, 12, 21),
          p,
        );
        canvas.drawCircle(const Offset(12, 11), 2, p);
      case WidgetIcon.shield:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3)
            ..lineTo(19, 6)
            ..lineTo(19, 11)
            ..cubicTo(19, 16, 16, 19, 12, 21)
            ..cubicTo(8, 19, 5, 16, 5, 11)
            ..lineTo(5, 6)
            ..close(),
          p,
        );
    }
  }

  @override
  bool shouldRepaint(_Icon old) => old.color != color || old.icon != icon;
}
