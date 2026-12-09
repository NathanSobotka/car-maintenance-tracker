import 'package:material_ui/material_ui.dart';

import '../features/garage/garage_models.dart';
import 'drawn_car.dart';
import 'widget_card.dart';
import 'widget_look.dart';

/// What the Hero widget shows, from a car's summary.
class HeroData {
  const HeroData({
    required this.name,
    required this.number,
    required this.unit,
    required this.caption,
    required this.nextLine,
    this.nextWhen,
    this.photoPath,
    this.photoIsCutout = true,
  });

  final String name;
  final String number;
  final String unit;
  final String caption;

  /// For example "Tires". Null hides the line.
  final String? nextLine;
  final String? nextWhen;
  final String? photoPath;
  final bool photoIsCutout;

  factory HeroData.from(VehicleSummary v) {
    final first = v.reminders.isEmpty ? null : v.reminders.first;
    final second = v.reminders.length < 2 ? null : v.reminders[1];
    var number = '';
    var unit = '';
    var caption = 'No reminders yet';
    if (first != null) {
      final value = first.valueText;
      if (value.endsWith(' mi')) {
        number = value.substring(0, value.length - 3);
        unit = ' mi';
      } else {
        number = value;
      }
      caption = 'to ${first.service.toLowerCase()}';
    }
    return HeroData(
      name: v.shortName,
      number: number,
      unit: unit,
      caption: caption,
      nextLine: second?.service,
      nextWhen: second?.valueText,
      photoPath: v.row.photoCutoutPath ?? v.row.photoOriginalPath,
      photoIsCutout: v.row.photoCutoutPath != null,
    );
  }
}

/// The Hero widget, 4 by 2 (350 by 170). Measurements are from DESIGN.md,
/// "Hero, 4 by 2".
class HeroWidget extends StatelessWidget {
  const HeroWidget({super.key, required this.data, required this.look});

  static const double width = 350;
  static const double height = 170;

  final HeroData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final p = look.palette;
    final shadows = look.style == WidgetCardStyle.clear
        ? null
        : null;
    TextStyle t(double size, FontWeight w, Color c, {double? height}) => TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: w,
      color: c,
      height: height,
      shadows: look.style == WidgetCardStyle.clear
          ? const [Shadow(color: Color(0xA6000000), blurRadius: 4, offset: Offset(0, 1))]
          : shadows,
      decoration: TextDecoration.none,
    );
    return WidgetCard(
      look: look,
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(left: 18, top: 16, child: Text(data.name, style: t(15, FontWeight.w600, p.muted))),
          Positioned(
            left: 18,
            top: 16 + 18 + 4,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: data.number, style: t(46, FontWeight.w700, p.text, height: 1.05)),
                  if (data.unit.isNotEmpty) TextSpan(text: data.unit, style: t(18, FontWeight.w600, p.muted)),
                ],
              ),
            ),
          ),
          Positioned(left: 18, top: 96, child: Text(data.caption, style: t(13, FontWeight.w400, p.muted))),
          if (data.nextLine != null)
            Positioned(
              left: 18,
              bottom: 14,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'Next: ', style: t(13, FontWeight.w400, p.muted)),
                    TextSpan(
                      text: '${data.nextLine}, ${data.nextWhen}',
                      style: t(13, FontWeight.w600, p.text),
                    ),
                  ],
                ),
              ),
            ),
          // The spec's 96 by 180 car box at left 200, top -5, turned: its
          // visual box is 180 by 96 around the same centre (248, 85).
          Positioned(
            left: 248 - 90,
            top: 85 - 48,
            child: CarArt(
              width: 180,
              height: 96,
              photoPath: data.photoPath,
              photoIsCutout: data.photoIsCutout,
            ),
          ),
        ],
      ),
    );
  }
}
