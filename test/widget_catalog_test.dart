import 'package:car_vitals/features/garage/garage_models.dart';
import 'package:car_vitals/ui/theme/app_theme.dart';
import 'package:car_vitals/widgets_home/widget_catalog.dart';
import 'package:car_vitals/widgets_home/widget_data.dart';
import 'package:car_vitals/widgets_home/widget_look.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

WidgetData sample({bool empty = false}) {
  const first = ReminderSummary(
    service: 'Oil change',
    vehicleName: 'Rogue',
    valueText: '750 mi',
    isWarning: true,
  );
  return WidgetData(
    model: 'Rogue',
    statusWord: empty ? 'All good' : 'Due soon',
    status: empty ? VehicleStatus.allCaughtUp : VehicleStatus.dueSoon,
    mileage: 48250,
    mileageEstimated: !empty,
    photoPath: null,
    photoIsCutout: false,
    openRecalls: empty ? 0 : 1,
    trackingOn: !empty,
    first: empty ? null : first,
    progress: empty ? null : 0.85,
    health: empty
        ? const []
        : const [
            HealthRing('Oil', 85, VehicleStatus.dueSoon),
            HealthRing('Tires', 60, VehicleStatus.allCaughtUp),
            HealthRing('Brakes', 40, VehicleStatus.allCaughtUp),
            HealthRing('Battery', 98, VehicleStatus.overdue),
          ],
    countdownDays: empty ? null : 12,
    countdownDate: empty ? null : DateTime(2026, 12, 21),
    countdownLabel: empty ? null : 'Inspection',
    countdownProgress: 0.8,
    spentThisYear: empty ? null : 1284,
    spentChange: empty ? null : -12,
    monthBars: const [40, 0, 120, 60, 0, 210],
    monthLetters: const ['J', 'A', 'S', 'O', 'N', 'D'],
    todayMiles: empty ? 0 : 23.4,
    todayTrips: empty ? 0 : 3,
    todaySegments: empty ? const [] : const [(0.1, 0.2), (0.45, 0.55), (0.95, 1.0)],
    streakCells: List.generate(28, (i) => i < 20 ? (i % 3) : -1),
    daysDrivenThisMonth: empty ? 0 : 18,
    milesThisMonth: empty ? 0 : 412,
    checklist: empty
        ? const []
        : const [
            CheckRow('Tires', CheckState.done, null),
            CheckRow('Oil', CheckState.dueSoon, '750 mi'),
            CheckRow('Brakes', CheckState.later, 'Aug'),
          ],
    timeline: empty
        ? const []
        : const [
            TimelineDot('Jan', '40,100'),
            TimelineDot('Jun', '44,300'),
            TimelineDot('Nov', '47,500'),
          ],
    timelineNext: empty ? null : '50,500',
    timelineInterval: empty ? null : 'Every 5,000 mi or 6 months',
    costPerMile: empty ? null : 0.18,
    costDetail: empty ? null : r'$1,284 over about 7,100 mi',
    bigMilesLeft: empty ? null : 11750,
    bigTarget: empty ? null : 60000,
    bigProgress: 0.6,
    bigNote: empty ? null : 'Timing belt',
    parkedAt: empty ? null : DateTime(2026, 12, 9, 13, 5),
    parkedAgo: empty ? null : '2 h ago',
  );
}

void main() {
  test('there are 17 widgets with unique ids', () {
    expect(widgetKinds.length, 17);
    expect({for (final k in widgetKinds) k.id}.length, 17);
    expect(widgetKindById('gauge')?.name, 'Oil gauge');
    expect(widgetKindById('nope'), isNull);
  });

  for (final empty in [false, true]) {
    for (final style in WidgetCardStyle.values) {
      for (final kind in widgetKinds) {
        testWidgets(
          '${kind.name} draws at ${kind.width.round()}x${kind.height.round()} in ${style.label}${empty ? ' with no data' : ''}',
          (tester) async {
            for (final dark in [true, false]) {
              await tester.pumpWidget(
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: MediaQuery(
                    data: const MediaQueryData(),
                    child: Center(
                      child: kind.build(sample(empty: empty), WidgetLook(style: style, dark: dark)),
                    ),
                  ),
                ),
              );
              expect(tester.takeException(), isNull, reason: '${kind.name} ${style.label} dark=$dark');
              final size = tester.getSize(find.byType(Stack).first);
              expect(size.width, kind.width);
              expect(size.height, kind.height);
            }
          },
        );
      }
    }
  }
}
