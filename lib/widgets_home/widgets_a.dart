import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/theme/app_theme.dart';
import 'drawn_car.dart';
import 'widget_card.dart';
import 'widget_data.dart';
import 'widget_kit.dart';
import 'widget_look.dart';

final NumberFormat _int = NumberFormat('#,###', 'en_US');

/// Shared frame: a card of a fixed size with absolutely placed children, as
/// in docs/WIDGETS.md.
class WidgetFrame extends StatelessWidget {
  const WidgetFrame({
    super.key,
    required this.look,
    required this.width,
    required this.height,
    required this.children,
  });

  final WidgetLook look;
  final double width;
  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => WidgetCard(
    look: look,
    width: width,
    height: height,
    child: Stack(clipBehavior: Clip.none, children: children),
  );
}

Widget _pos({double? l, double? t, double? r, double? b, required Widget child}) =>
    Positioned(left: l, top: t, right: r, bottom: b, child: child);

/// An empty state: text centered vertically in the space under the header.
Widget emptyBody({required double side, required List<Widget> lines}) => Positioned(
  left: side,
  right: side,
  top: 36,
  bottom: 16,
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: lines,
  ),
);

/// 1. Service health, 4 by 2.
class ServiceHealthWidget extends StatelessWidget {
  const ServiceHealthWidget({super.key, required this.data, required this.look});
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
        _pos(
          l: 18,
          t: 14,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: data.model, style: k.t(13, FontWeight.w700)),
                TextSpan(text: ' · Service health', style: k.muted(13)),
              ],
            ),
          ),
        ),
        if (data.health.isEmpty)
          emptyBody(side: 18, lines: [Text('Log a service to see how each one is wearing.', style: k.muted(13))])
        else
          _pos(
            l: 0,
            r: 0,
            t: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (final r in data.health)
                    Column(
                      children: [
                        SizedBox(
                          width: 64,
                          height: 64,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(
                                size: const Size(64, 64),
                                painter: RingPainter(
                                  track: k.p.track,
                                  color: k.status(r.status),
                                  stroke: 6,
                                  fraction: r.percent / 100,
                                ),
                              ),
                              Text('${r.percent}', style: k.t(16, FontWeight.w700)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(r.label, style: k.muted(12), maxLines: 1),
                      ],
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 2. Odometer, 4 by 1.
class OdometerWidget extends StatelessWidget {
  const OdometerWidget({super.key, required this.data, required this.look});
  static const double w = 350, h = 80;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final digits = data.mileage.toString().padLeft(6, '0');
    final split = digits.length - 3;
    Widget tile(String c) => Container(
      width: 30,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: k.p.text.withValues(alpha: 0.12),
        border: Border.all(color: k.p.text.withValues(alpha: 0.16)),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        c,
        style: k.t(24, FontWeight.w700).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(l: 18, t: 12, child: Text(data.model.toUpperCase(), style: k.t(11, FontWeight.w700, color: k.p.muted, ls: 1))),
        _pos(
          l: 18,
          t: 30,
          child: Row(
            children: [
              for (var i = 0; i < digits.length; i++) ...[
                if (i == split)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Opacity(opacity: 0.5, child: Text(',', style: k.t(16, FontWeight.w700))),
                  ),
                if (i > 0 && i != split) const SizedBox(width: 4),
                if (i == split) const SizedBox(width: 3),
                tile(digits[i]),
              ],
            ],
          ),
        ),
        _pos(
          r: 18,
          t: 26,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('mi', style: k.t(15, FontWeight.w700)),
              Text(
                data.mileageEstimated ? 'estimated' : 'typed',
                style: k.t(11, FontWeight.w400, color: data.mileageEstimated ? k.p.accent : k.p.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 3. Quick actions, 4 by 1.
class QuickActionsWidget extends StatelessWidget {
  const QuickActionsWidget({super.key, required this.data, required this.look});
  static const double w = 350, h = 80;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    Widget item(WidgetIcon icon, String label) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: k.p.text.withValues(alpha: 0.12),
            border: Border.all(color: k.p.text.withValues(alpha: 0.20)),
          ),
          child: WidgetIconView(icon, color: k.p.text),
        ),
        const SizedBox(height: 2),
        Text(label, style: k.muted(10)),
      ],
    );
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                item(WidgetIcon.plus, 'Log'),
                item(WidgetIcon.gauge, 'Miles'),
                item(WidgetIcon.pin, 'Parked'),
                item(WidgetIcon.shield, 'Recalls'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 4. Car portrait, 2 by 3.
class PortraitWidget extends StatelessWidget {
  const PortraitWidget({super.key, required this.data, required this.look});
  static const double w = 170, h = 284;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final c = k.status(data.status);
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  k.p.text.withValues(alpha: 0.14),
                  k.p.background.withValues(alpha: 0.80),
                  k.p.background.withValues(alpha: 0.80),
                ],
                stops: const [0, 0.7, 1],
              ),
            ),
          ),
        ),
        _pos(
          l: 38,
          t: 16,
          child: CarArt(
            width: 94,
            height: 178,
            turned: false,
            photoPath: data.photoPath,
            photoIsCutout: data.photoIsCutout,
            body: k.p.carBody,
            roof: k.p.carRoof,
          ),
        ),
        _pos(l: 16, b: 44, child: Text(data.model, style: k.t(24, FontWeight.w800, ls: -0.5))),
        _pos(
          l: 16,
          b: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.18),
              border: Border.all(color: c.withValues(alpha: 0.40)),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 7, height: 7, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text(data.statusWord, style: k.t(12, FontWeight.w600, color: c)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 5. Countdown, 2 by 2.
class CountdownWidget extends StatelessWidget {
  const CountdownWidget({super.key, required this.data, required this.look});
  static const double w = 170, h = 170;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final days = data.countdownDays;
    if (days == null) {
      return WidgetFrame(
        look: look,
        width: w,
        height: h,
        children: [
          _pos(l: 16, t: 16, child: Text('Countdown', style: k.muted(12))),
          emptyBody(side: 16, lines: [Text('Add a reminder with a date to count down to it.', style: k.muted(13))]),
        ],
      );
    }
    final overdue = days < 0;
    final n = days.abs();
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(
          l: 16,
          t: 14,
          child: Text('${data.countdownLabel} ${overdue ? 'overdue by' : 'in'}', style: k.muted(12)),
        ),
        _pos(
          l: 16,
          t: 54,
          child: Text(
            '$n',
            style: k.t(56, FontWeight.w800, ls: -2, lh: 1, color: overdue ? k.bad : k.p.text),
          ),
        ),
        _pos(
          l: 16,
          t: 116,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: n == 1 ? 'day' : 'days', style: k.t(13, FontWeight.w600)),
                if (data.countdownDate != null)
                  TextSpan(
                    text: ' · ${DateFormat('MMM d', 'en_US').format(data.countdownDate!)}',
                    style: k.muted(13),
                  ),
              ],
            ),
          ),
        ),
        _pos(
          r: 16,
          t: 16,
          child: SizedBox(
            width: 40,
            height: 40,
            child: CustomPaint(
              painter: RingPainter(
                track: k.p.track,
                color: overdue ? k.bad : k.p.accent,
                stroke: 4,
                fraction: data.countdownProgress ?? 0,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 6. Recall alert, 2 by 2.
class RecallAlertWidget extends StatelessWidget {
  const RecallAlertWidget({super.key, required this.data, required this.look});
  static const double w = 170, h = 170;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final n = data.openRecalls;
    final alert = n > 0;
    final glyph = alert ? k.bad : k.good;
    const lava = WidgetColors.alertWash;
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        if (alert)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: k.p.isDark ? lava.withValues(alpha: 0.55) : lava.withValues(alpha: 0.10),
                border: Border.all(
                  color: k.p.isDark ? WidgetColors.alertRimDark : lava.withValues(alpha: 0.40),
                ),
                borderRadius: BorderRadius.circular(look.radius),
              ),
            ),
          ),
        _pos(l: 16, t: 16, child: WidgetIconView(WidgetIcon.shield, color: glyph, size: 26)),
        _pos(
          l: 16,
          t: 56,
          child: Text(alert ? '$n open' : 'No open', style: k.t(20, FontWeight.w700)),
        ),
        _pos(
          l: 16,
          t: 82,
          child: Text(alert && n == 1 ? 'recall' : 'recalls', style: k.t(20, FontWeight.w700)),
        ),
        _pos(
          l: 16,
          b: 12,
          child: Text(alert ? 'Tap to review' : 'All clear', style: k.t(11, FontWeight.w400, color: glyph)),
        ),
      ],
    );
  }
}

/// 7. Spending, 4 by 2.
class SpendingWidget extends StatelessWidget {
  const SpendingWidget({super.key, required this.data, required this.look});
  static const double w = 350, h = 170;
  final WidgetData data;
  final WidgetLook look;

  @override
  Widget build(BuildContext context) {
    final k = WK(look);
    final spent = data.spentThisYear;
    final tallest = data.monthBars.fold<double>(0, (a, b) => b > a ? b : a);
    final change = data.spentChange;
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(l: 18, t: 16, child: Text('Spent on the ${data.model} this year', style: k.muted(13))),
        _pos(
          l: 18,
          t: 38,
          child: Text(
            spent == null ? 'Nothing yet' : '\$${_int.format(spent.round())}',
            style: k.t(spent == null ? 28 : 42, FontWeight.w800, ls: -1.5),
          ),
        ),
        if (change != null)
          _pos(
            l: 18,
            b: 14,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${change <= 0 ? '↓' : '↑'} ${change.abs()}%',
                    style: k.t(12, FontWeight.w400, color: change <= 0 ? k.good : k.bad),
                  ),
                  TextSpan(text: ' vs last year', style: k.muted(12)),
                ],
              ),
            ),
          ),
        _pos(
          r: 18,
          b: 14,
          child: SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < data.monthBars.length; i++) ...[
                  if (i > 0) const SizedBox(width: 7),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        width: 16,
                        height: tallest <= 0 ? 4 : (data.monthBars[i] / tallest * 76).clamp(4, 76).toDouble(),
                        decoration: BoxDecoration(
                          color: i == data.monthBars.length - 1 ? k.p.accent : k.p.text.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data.monthLetters[i],
                        style: k.t(10, FontWeight.w400, color: i == data.monthBars.length - 1 ? k.p.accent : k.p.muted),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 8. Today's drives, 4 by 2.
class TodayDrivesWidget extends StatelessWidget {
  const TodayDrivesWidget({super.key, required this.data, required this.look});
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
          _pos(l: 18, t: 16, child: Text('Today', style: k.muted(13))),
          emptyBody(side: 18, lines: [
            Text('Turn on trip tracking', style: k.t(22, FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Settings, then Mileage tracking.', style: k.muted(13)),
          ]),
        ],
      );
    }
    final trips = data.todayTrips;
    return WidgetFrame(
      look: look,
      width: w,
      height: h,
      children: [
        _pos(l: 18, t: 16, child: Text('Today', style: k.muted(13))),
        _pos(
          l: 18,
          t: 36,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: data.todayMiles.toStringAsFixed(1), style: k.t(42, FontWeight.w800, ls: -1.5)),
                TextSpan(text: ' mi', style: k.t(18, FontWeight.w600, color: k.p.muted)),
              ],
            ),
          ),
        ),
        _pos(
          l: 18,
          t: 96,
          child: Text(
            trips == 0 ? 'No trips yet · tracked by Bluetooth' : '$trips ${trips == 1 ? 'trip' : 'trips'} · tracked by Bluetooth',
            style: k.muted(12),
          ),
        ),
        _pos(
          l: 18,
          r: 18,
          b: 30,
          child: LayoutBuilder(
            builder: (context, c) => SizedBox(
              height: 8,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: k.p.text.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  for (var i = 0; i < data.todaySegments.length; i++)
                    Positioned(
                      left: data.todaySegments[i].$1 * c.maxWidth,
                      width: ((data.todaySegments[i].$2 - data.todaySegments[i].$1) * c.maxWidth).clamp(4, c.maxWidth).toDouble(),
                      top: 0,
                      height: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: i == data.todaySegments.length - 1 && data.todaySegments[i].$2 >= 0.99 ? k.p.accent : k.route,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        _pos(
          l: 18,
          r: 18,
          b: 10,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (final s in const ['6 AM', '12 PM', '6 PM', 'Now']) Text(s, style: k.muted(10))],
          ),
        ),
      ],
    );
  }
}
