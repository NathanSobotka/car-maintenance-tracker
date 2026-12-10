import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../ui/theme/app_theme.dart';

/// The drawn top view car from `assets/images/car_top_view_*.svg`, painted
/// from the same paths (160 by 300) so no SVG package is needed.
class DrawnCarPainter extends CustomPainter {
  const DrawnCarPainter({this.body = WidgetColors.carBodyDark, this.roof = WidgetColors.carRoofDark});

  final Color body;
  final Color roof;

  static const _black = WidgetColors.carWheel;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 160, size.height / 300);
    final fill = Paint()..style = PaintingStyle.fill;
    void rrect(double x, double y, double w, double h, double r, Color c) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        fill..color = c,
      );
    }

    // Wheels.
    rrect(14, 62, 12, 44, 5, _black);
    rrect(14, 196, 12, 44, 5, _black);
    rrect(134, 62, 12, 44, 5, _black);
    rrect(134, 196, 12, 44, 5, _black);
    // Body.
    canvas.drawPath(
      Path()
        ..moveTo(34, 60)
        ..cubicTo(34, 26, 56, 12, 80, 12)
        ..cubicTo(104, 12, 126, 26, 126, 60)
        ..lineTo(132, 232)
        ..cubicTo(132, 270, 108, 288, 80, 288)
        ..cubicTo(52, 288, 28, 270, 28, 232)
        ..close(),
      fill..color = body,
    );
    // Bonnet shine.
    canvas.drawPath(
      Path()
        ..moveTo(46, 62)
        ..cubicTo(46, 40, 62, 28, 80, 28)
        ..cubicTo(98, 28, 114, 40, 114, 62)
        ..close(),
      fill..color = WidgetColors.carGlass,
    );
    // Windscreen, roof, rear window.
    canvas.drawPath(
      Path()..moveTo(46, 96)..lineTo(114, 96)..lineTo(120, 128)..lineTo(40, 128)..close(),
      fill..color = _black,
    );
    rrect(42, 128, 76, 62, 10, roof);
    canvas.drawPath(
      Path()..moveTo(40, 190)..lineTo(120, 190)..lineTo(112, 214)..lineTo(48, 214)..close(),
      fill..color = _black,
    );
    // Mirrors, headlights, tail lights.
    rrect(22, 104, 14, 10, 4, body);
    rrect(124, 104, 14, 10, 4, body);
    rrect(44, 20, 20, 5, 2, WidgetColors.headlight);
    rrect(96, 20, 20, 5, 2, WidgetColors.headlight);
    rrect(40, 268, 24, 5, 2, WidgetColors.taillight);
    rrect(96, 268, 24, 5, 2, WidgetColors.taillight);
    canvas.restore();
  }

  @override
  bool shouldRepaint(DrawnCarPainter old) => old.body != body || old.roof != roof;
}

/// The car in a widget, laid out in its *visual* box: [width] by [height] as
/// it appears on the widget. That is the user's photo when there is one,
/// otherwise the drawn car turned so the nose points right. For the drawn car
/// the spec's box (for example 96 by 180) is this box with width and height
/// swapped, centered on the same point.
class CarArt extends StatelessWidget {
  const CarArt({
    super.key,
    required this.width,
    required this.height,
    this.photoPath,
    this.photoIsCutout = true,
    this.turned = true,
    this.body = WidgetColors.carBodyDark,
    this.roof = WidgetColors.carRoofDark,
  });

  /// The drawn car's colors, from the card's palette.
  final Color body;
  final Color roof;

  /// False for the portrait widget: the drawn car stays nose up.
  final bool turned;

  final double width;
  final double height;
  final String? photoPath;
  final bool photoIsCutout;

  @override
  Widget build(BuildContext context) {
    final p = photoPath;
    if (p != null) {
      final image = Image.file(
        File(p),
        width: width,
        height: height,
        fit: photoIsCutout ? BoxFit.contain : BoxFit.cover,
        cacheWidth: 600,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
      return SizedBox(
        width: width,
        height: height,
        child: photoIsCutout
            ? image
            : ClipRRect(borderRadius: BorderRadius.circular(14), child: image),
      );
    }
    if (!turned) {
      return SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: DrawnCarPainter(body: body, roof: roof)),
      );
    }
    return SizedBox(
      width: width,
      height: height,
      child: OverflowBox(
        minWidth: height,
        maxWidth: height,
        minHeight: width,
        maxHeight: width,
        child: SizedBox(
          width: height,
          height: width,
          child: Transform.rotate(
            angle: math.pi / 2,
            child: CustomPaint(painter: DrawnCarPainter(body: body, roof: roof)),
          ),
        ),
      ),
    );
  }
}
