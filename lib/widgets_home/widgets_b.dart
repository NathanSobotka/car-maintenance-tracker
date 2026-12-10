import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../features/garage/formatters.dart';
import '../ui/theme/app_theme.dart';
import 'drawn_car.dart';
import 'widget_data.dart';
import 'widget_kit.dart';
import 'widget_look.dart';
import 'widgets_a.dart';

final NumberFormat _int = NumberFormat('#,###', 'en_US');

Widget _pos({double? l, double? t, double? r, double? b, required Widget child}) =>
    Positioned(left: l, top: t, right: r, bottom: b, child: child);

/// "Oil in 750 mi" or "Tires due Jun 1".
String _dueLine(WidgetData d) {
  final r = d.first;
  if (r == null) return 'No reminders yet';
  final v = d.firstShort ?? r.valueText;
  final left = d.firstMilesLeft;
  if (left == null) return '${r.service} due $v';
  if (left < 0) return '${r.service} $v';
  if (v == 'Due now') return '${r.service} due now';
  if (left <= 0) return '${r.service} probably due now';
  return '${r.service} in $v';
}

/// 9. Car first, 4 by 2.
class CarFirstWidget extends StatelessWidget {
  const CarFirstWidget({super.key, required this.data, required this.look});
  static const double w = 350, h = 170;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  k.p.background.withValues(alpha: 0.70),
                  k.p.background.withValues(alpha: 0.15),
                ],
              ),
            ),
          ),
        ),
        _pos(
          l: 160,
          t: 34,
          child: CarArt(width: 172, height: 90, photoPath: data.photoPath, photoIsCutout: data.photoIsCutout, body: k.p.carBody, roof: k.p.carRoof),
        ),
        _pos(l: 18, t: 16, child: Text(data.model.toUpperCase(), style: k.t(12, FontWeight.w700, ls: 1))),
        _pos(
          l: 18,
          b: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data.statusWord, style: k.t(26, FontWeight.w800, ls: -0.5)),
              Text(
                '${_dueLine(data)} · ${_int.format(data.mileage)} mi${data.mileageEstimated ? ' est.' : ''}',
                style: k.muted(12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 10. Next service bar, 4 by 1.
class NextServiceBarWidget extends StatelessWidget {
  const NextServiceBarWidget({super.key, required this.data, required this.look});
  static const double w = 350, h = 80;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final r = data.first;
    final c = k.status(data.firstStatus ?? VehicleStatus.allCaughtUp);
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(
          l: 18,
          t: 14,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: r?.service ?? 'No reminders yet', style: k.t(15, FontWeight.w700)),
                if (r != null) TextSpan(text: ' · ${data.model}', style: k.t(15, FontWeight.w500, color: k.p.muted)),
              ],
            ),
          ),
        ),
        if (r != null)
          _pos(r: 18, t: 14, child: Text(data.firstShort ?? r.valueText, style: k.t(15, FontWeight.w700, color: data.firstStatus == VehicleStatus.allCaughtUp ? k.p.text : c))),
        _pos(
          l: 18,
          r: 18,
          b: 16,
          child: LayoutBuilder(
            builder: (context, box) => Container(
              height: 14,
              decoration: BoxDecoration(color: k.p.track, borderRadius: BorderRadius.circular(7)),
              alignment: Alignment.centerLeft,
              child: Container(
                width: box.maxWidth * (data.progress ?? 0).clamp(0.0, 1.0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  gradient: LinearGradient(colors: [c.withValues(alpha: 0.55), c]),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 11. Oil gauge, 2 by 2.
class GaugeWidget extends StatelessWidget {
  const GaugeWidget({super.key, required this.data, required this.look});
  static const double w = 170, h = 170;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final r = data.first;
    final left = data.firstMilesLeft;
    final est = data.firstMilesEstimated;
    final miles = left != null && left > 0;
    final String number;
    final String caption;
    if (r == null) {
      number = '–';
      caption = 'No reminders yet';
    } else if (left == null) {
      number = data.firstShort ?? r.valueText;
      caption = '${r.service} due';
    } else if (left < 0) {
      number = formatNumber(-left);
      caption = 'Miles over on ${r.service.toLowerCase()}';
    } else if (!miles) {
      number = 'Now';
      caption = est ? '${r.service} probably due' : '${r.service} due';
    } else {
      // GPS miles are an estimate (CLAUDE.md): "~" marks it.
      number = '${est ? '~' : ''}${formatNumber(left)}';
      caption = 'Miles until next ${r.service.toLowerCase()}';
    }
    final c = k.status(data.firstStatus ?? VehicleStatus.allCaughtUp);
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(
          l: 20,
          t: 20,
          child: SizedBox(
            width: 130,
            height: 80,
            child: CustomPaint(
              painter: GaugePainter(track: k.p.track, color: c, fraction: data.progress ?? 0),
            ),
          ),
        ),
        // Held to the width inside the arc: a long number such as "~12,450"
        // shrinks instead of running over it.
        _pos(
          l: 43,
          t: 62,
          child: SizedBox(
            width: 84,
            height: 42,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(number, style: k.t(34, FontWeight.w800, ls: -1)),
            ),
          ),
        ),
        _pos(
          l: 0,
          r: 0,
          t: 104,
          child: Center(
            child: Text(
              caption,
              style: k.muted(12),
            ),
          ),
        ),
        _pos(l: 0, r: 0, b: 14, child: Center(child: Text(data.model, style: k.t(13, FontWeight.w600)))),
      ],
    );
  }
}

/// 12. Checklist, 2 by 2.
class ChecklistWidget extends StatelessWidget {
  const ChecklistWidget({super.key, required this.data, required this.look});
  static const double w = 170, h = 170;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    Widget marker(CheckState s) {
      final border = switch (s) {
        CheckState.done => k.good,
        CheckState.dueSoon => k.p.accent,
        CheckState.later => k.p.text.withValues(alpha: 0.40),
      };
      return Container(
        width: 18,
        height: 18,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: s == CheckState.done ? k.good.withValues(alpha: 0.25) : null,
          border: Border.all(color: border, width: 1.5),
        ),
        child: s == CheckState.done ? Text('✓', style: k.t(11, FontWeight.w400, color: k.good)) : null,
      );
    }

    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(l: 16, t: 14, child: Text('${data.model} checklist', style: k.t(13, FontWeight.w700))),
        if (data.checklist.isEmpty)
          emptyBody(side: 16, lines: [Text('Log a service to build a checklist.', style: k.muted(13))])
        else
          _pos(
            l: 16,
            r: 16,
            t: 42,
            child: Column(
              children: [
                for (final row in data.checklist.take(3))
                  SizedBox(
                    height: 30,
                    child: Row(
                      children: [
                        marker(row.state),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            row.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: row.state == CheckState.later
                                ? k.muted(13)
                                : k.t(13, row.state == CheckState.dueSoon ? FontWeight.w700 : FontWeight.w400),
                          ),
                        ),
                        if (row.value != null)
                          Text(
                            row.value!,
                            style: k.t(12, FontWeight.w400, color: row.state == CheckState.dueSoon ? k.p.accent : k.p.muted),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter(this.drawMap, this.ground, this.roads, this.pin, this.haloPin, this.dot, this.showPin);

  /// False over a real map picture: only the pin is drawn.
  final bool drawMap;

  final Color ground;
  final Color roads;
  final Color pin;
  final Color haloPin;
  final Color dot;
  final bool showPin;

  @override
  void paint(Canvas canvas, Size size) {
    if (drawMap) {
      canvas.drawRect(Offset.zero & size, Paint()..color = ground);
      Paint road(double w) => Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = roads;
      canvas.drawLine(const Offset(0, 120), const Offset(350, 70), road(14));
      canvas.drawLine(const Offset(110, 0), const Offset(150, 170), road(10));
      canvas.drawLine(const Offset(250, 0), const Offset(270, 170), road(8));
    }
    if (!showPin) return;
    // The real map is centred on the spot, so the pin goes in the middle.
    final at = drawMap ? const Offset(178, 85) : size.center(Offset.zero);
    canvas.drawCircle(at, 14, Paint()..color = haloPin);
    canvas.drawCircle(at, 9, Paint()..color = pin);
    canvas.drawCircle(at, 3.5, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.drawMap != drawMap || old.ground != ground || old.roads != roads || old.pin != pin || old.showPin != showPin;
}

/// 13. Parked map, 4 by 2. A picture of the real Google map around the spot
/// when the app could make one (MapSnapshot.kt), with the pin drawn on top at
/// its centre. Otherwise a drawn placeholder map.
class ParkedMapWidget extends StatelessWidget {
  const ParkedMapWidget({super.key, required this.data, required this.look});
  static const double w = 350, h = 170;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final has = data.parkedAt != null;
    final dark = k.p.isDark;
    final map = has ? data.mapPath : null;
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        if (map != null)
          Positioned.fill(
            child: Image.file(
              File(map),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        Positioned.fill(
          child: CustomPaint(
            painter: _MapPainter(
              map == null,
              dark ? WidgetColors.mapLandDark : WidgetColors.mapLandLight,
              dark ? WidgetColors.mapRoadDark : WidgetColors.mapRoadLight,
              k.route,
              k.route.withValues(alpha: 0.25),
              dark ? WidgetColors.mapPinDotDark : WidgetColors.mapPinDotLight,
              has,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 62,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [k.p.background.withValues(alpha: 0.92), k.p.background.withValues(alpha: 0)],
              ),
            ),
          ),
        ),
        _pos(
          l: 18,
          b: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                has ? 'Parked ${DateFormat('h:mm a', 'en_US').format(data.parkedAt!)}' : 'No parking spot yet',
                style: k.muted(12),
              ),
              if (has) Text(data.parkedAgo ?? '', style: k.t(18, FontWeight.w700)),
            ],
          ),
        ),
        if (has)
          _pos(
            r: 16,
            b: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: k.p.text.withValues(alpha: 0.16),
                border: Border.all(color: k.p.text.withValues(alpha: 0.24)),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text('Walk back', style: k.t(12, FontWeight.w600)),
            ),
          ),
      ],
    );
  }
}

/// 14. Driving streak, 4 by 2.
class StreakWidget extends StatelessWidget {
  const StreakWidget({super.key, required this.data, required this.look});
  static const double w = 350, h = 170;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    if (!data.trackingOn) {
      return WidgetFrame(
        look: look,
        width: w,
        height: h,
        children: [
          _pos(l: 18, t: 16, child: Text('This month', style: k.muted(13))),
          emptyBody(side: 18, lines: [
            Text('Turn on trip tracking', style: k.t(22, FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Settings, then Mileage tracking.', style: k.muted(13)),
          ]),
        ],
      );
    }
    Color cell(int v) => switch (v) {
      -1 => k.p.text.withValues(alpha: 0.05),
      0 => k.p.text.withValues(alpha: 0.14),
      1 => k.route.withValues(alpha: 0.45),
      2 => k.route,
      _ => k.p.accent,
    };
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(l: 18, t: 38, child: Text('This month', style: k.muted(13))),
        _pos(
          l: 18,
          t: 56,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${data.daysDrivenThisMonth}', style: k.t(40, FontWeight.w800, ls: -1.5)),
                TextSpan(text: ' days driven', style: k.t(16, FontWeight.w600, color: k.p.muted)),
              ],
            ),
          ),
        ),
        _pos(l: 18, t: 112, child: Text('${_int.format(data.milesThisMonth.round())} mi total', style: k.muted(12))),
        _pos(
          r: 18,
          t: 44,
          child: Column(
            children: [
              for (var row = 0; row < 4; row++) ...[
                if (row > 0) const SizedBox(height: 6),
                Row(
                  children: [
                    for (var col = 0; col < 7; col++) ...[
                      if (col > 0) const SizedBox(width: 6),
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: cell(data.streakCells.length == 28 ? data.streakCells[row * 7 + col] : -1),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 15. Service timeline, 4 by 2.
class TimelineWidget extends StatelessWidget {
  const TimelineWidget({super.key, required this.data, required this.look});
  static const double w = 350, h = 170;
  final WidgetData data;
  final WidgetLook look;

  static const _pastLefts = [22.0, 100.0, 176.0];

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final r = data.first;
    if (r == null) {
      return WidgetFrame(
        look: look,
        width: w,
        height: h,
        children: [
          _pos(l: 18, t: 16, child: Text('${data.model} · Service timeline', style: k.muted(13))),
          emptyBody(side: 18, lines: [Text('Log a service to see its history.', style: k.muted(13))]),
        ],
      );
    }
    final past = data.timeline;
    final lefts = _pastLefts.sublist(_pastLefts.length - past.length);
    Widget label(double left, double width, String a, String b, {Color? color, FontWeight? weight}) => _pos(
      l: left,
      t: 104,
      child: SizedBox(
        width: width,
        child: Text('$a\n$b', textAlign: TextAlign.center, style: k.t(11, weight ?? FontWeight.w400, color: color ?? k.p.muted)),
      ),
    );
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(
          l: 18,
          t: 16,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: data.model, style: k.t(13, FontWeight.w700)),
                TextSpan(text: ' · ${r.service}', style: k.muted(13)),
              ],
            ),
          ),
        ),
        _pos(l: 28, r: 28, t: 84, child: Container(height: 3, color: k.p.text.withValues(alpha: 0.20))),
        _pos(l: 28, t: 84, child: Container(width: 232, height: 3, color: k.good)),
        for (var i = 0; i < past.length; i++) ...[
          _pos(l: lefts[i], t: 78, child: Container(width: 14, height: 14, decoration: BoxDecoration(color: k.good, shape: BoxShape.circle))),
          label(lefts[i] - 8, 44, past[i].month, past[i].mileage),
        ],
        _pos(
          l: 254,
          t: 76,
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: k.p.text,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: k.p.text.withValues(alpha: 0.22), spreadRadius: 5)],
            ),
          ),
        ),
        label(236, 54, 'Now', _int.format(data.mileage), color: k.p.text, weight: FontWeight.w600),
        if (data.timelineNext != null) ...[
          _pos(
            l: 312,
            t: 78,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: k.p.accent.withValues(alpha: 0.20),
                border: Border.all(color: k.p.accent, width: 2),
              ),
            ),
          ),
          label(296, 46, 'Next', data.timelineNext!, color: k.p.accent),
        ],
        if (data.timelineInterval != null) _pos(l: 18, b: 12, child: Text(data.timelineInterval!, style: k.muted(12))),
      ],
    );
  }
}

/// 16. Cost per mile, 2 by 2.
class CostPerMileWidget extends StatelessWidget {
  const CostPerMileWidget({super.key, required this.data, required this.look});
  static const double w = 170, h = 170;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final cpm = data.costPerMile;
    final change = data.spentChange;
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(l: 16, t: 16, child: Text('Cost per mile', style: k.muted(12))),
        if (cpm == null)
          emptyBody(side: 16, lines: [Text('Needs a service cost and some mileage history.', style: k.muted(13))])
        else ...[
          _pos(l: 16, t: 38, child: Text('\$${cpm.toStringAsFixed(2)}', style: k.t(44, FontWeight.w800, ls: -2, color: k.good))),
          if (data.costDetail != null) _pos(l: 16, r: 8, t: 96, child: Text(data.costDetail!, style: k.muted(12))),
          if (change != null)
            _pos(
              l: 16,
              b: 14,
              child: Text(
                change <= 0 ? '↓ cheaper than last year' : '↑ costs more than last year',
                style: k.t(12, FontWeight.w600, color: change <= 0 ? k.good : k.bad),
              ),
            ),
        ],
      ],
    );
  }
}

/// 17. Next big service, 2 by 2.
class BigServiceWidget extends StatelessWidget {
  const BigServiceWidget({super.key, required this.data, required this.look});
  static const double w = 170, h = 170;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final left = data.bigMilesLeft;
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(l: 16, t: 16, child: Text('Next big service', style: k.muted(12))),
        if (left == null)
          emptyBody(side: 16, lines: [Text('Add a reminder at a high mileage, like 60,000.', style: k.muted(13))])
        else ...[
          _pos(l: 16, t: 38, child: Text(_int.format(left), style: k.t(34, FontWeight.w800, ls: -1))),
          _pos(l: 16, t: 78, child: Text('mi to ${_int.format(data.bigTarget)}', style: k.muted(13))),
          _pos(
            l: 16,
            r: 16,
            b: 30,
            child: LayoutBuilder(
              builder: (context, box) => Container(
                height: 8,
                decoration: BoxDecoration(color: k.p.track, borderRadius: BorderRadius.circular(4)),
                alignment: Alignment.centerLeft,
                child: Container(
                  width: box.maxWidth * (data.bigProgress ?? 0).clamp(0.0, 1.0),
                  decoration: BoxDecoration(color: k.goal, borderRadius: BorderRadius.circular(4)),
                ),
              ),
            ),
          ),
          if (data.bigNote != null) _pos(l: 16, r: 16, b: 10, child: Text(data.bigNote!, maxLines: 1, overflow: TextOverflow.ellipsis, style: k.muted(11))),
        ],
      ],
    );
  }
}

