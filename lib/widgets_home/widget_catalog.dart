import 'package:material_ui/material_ui.dart';

import 'widget_data.dart';
import 'widget_look.dart';
import 'widgets_a.dart';
import 'widgets_b.dart';

/// One kind of home screen widget from `docs/WIDGETS.md`. [id] is stored in
/// the database and used by the Android side, so it never changes.
class WidgetKind {
  const WidgetKind({
    required this.id,
    required this.name,
    required this.cols,
    required this.rows,
    required this.width,
    required this.height,
    required this.build,
  });

  final String id;
  final String name;

  /// Home screen grid cells, for example 4 by 2.
  final int cols;
  final int rows;

  /// The drawn size in logical pixels.
  final double width;
  final double height;

  final Widget Function(WidgetData data, WidgetLook look) build;

  String get size => '$cols×$rows';
}

/// The 17 widgets, in the order of docs/WIDGETS.md.
final List<WidgetKind> widgetKinds = [
  WidgetKind(id: 'health', name: 'Service health', cols: 4, rows: 2, width: ServiceHealthWidget.w, height: ServiceHealthWidget.h, build: (d, l) => ServiceHealthWidget(data: d, look: l)),
  WidgetKind(id: 'odometer', name: 'Odometer', cols: 4, rows: 1, width: OdometerWidget.w, height: OdometerWidget.h, build: (d, l) => OdometerWidget(data: d, look: l)),
  WidgetKind(id: 'actions', name: 'Quick actions', cols: 4, rows: 1, width: QuickActionsWidget.w, height: QuickActionsWidget.h, build: (d, l) => QuickActionsWidget(data: d, look: l)),
  WidgetKind(id: 'portrait', name: 'Car portrait', cols: 2, rows: 3, width: PortraitWidget.w, height: PortraitWidget.h, build: (d, l) => PortraitWidget(data: d, look: l)),
  WidgetKind(id: 'countdown', name: 'Countdown', cols: 2, rows: 2, width: CountdownWidget.w, height: CountdownWidget.h, build: (d, l) => CountdownWidget(data: d, look: l)),
  WidgetKind(id: 'recall', name: 'Recall alert', cols: 2, rows: 2, width: RecallAlertWidget.w, height: RecallAlertWidget.h, build: (d, l) => RecallAlertWidget(data: d, look: l)),
  WidgetKind(id: 'spending', name: 'Spending', cols: 4, rows: 2, width: SpendingWidget.w, height: SpendingWidget.h, build: (d, l) => SpendingWidget(data: d, look: l)),
  WidgetKind(id: 'drives', name: "Today's drives", cols: 4, rows: 2, width: TodayDrivesWidget.w, height: TodayDrivesWidget.h, build: (d, l) => TodayDrivesWidget(data: d, look: l)),
  WidgetKind(id: 'carfirst', name: 'Car first', cols: 4, rows: 2, width: CarFirstWidget.w, height: CarFirstWidget.h, build: (d, l) => CarFirstWidget(data: d, look: l)),
  WidgetKind(id: 'nextbar', name: 'Next service bar', cols: 4, rows: 1, width: NextServiceBarWidget.w, height: NextServiceBarWidget.h, build: (d, l) => NextServiceBarWidget(data: d, look: l)),
  WidgetKind(id: 'gauge', name: 'Oil gauge', cols: 2, rows: 2, width: GaugeWidget.w, height: GaugeWidget.h, build: (d, l) => GaugeWidget(data: d, look: l)),
  WidgetKind(id: 'checklist', name: 'Checklist', cols: 2, rows: 2, width: ChecklistWidget.w, height: ChecklistWidget.h, build: (d, l) => ChecklistWidget(data: d, look: l)),
  WidgetKind(id: 'parked', name: 'Parked map', cols: 4, rows: 2, width: ParkedMapWidget.w, height: ParkedMapWidget.h, build: (d, l) => ParkedMapWidget(data: d, look: l)),
  WidgetKind(id: 'streak', name: 'Driving streak', cols: 4, rows: 2, width: StreakWidget.w, height: StreakWidget.h, build: (d, l) => StreakWidget(data: d, look: l)),
  WidgetKind(id: 'timeline', name: 'Service timeline', cols: 4, rows: 2, width: TimelineWidget.w, height: TimelineWidget.h, build: (d, l) => TimelineWidget(data: d, look: l)),
  WidgetKind(id: 'costmile', name: 'Cost per mile', cols: 2, rows: 2, width: CostPerMileWidget.w, height: CostPerMileWidget.h, build: (d, l) => CostPerMileWidget(data: d, look: l)),
  WidgetKind(id: 'bigservice', name: 'Next big service', cols: 2, rows: 2, width: BigServiceWidget.w, height: BigServiceWidget.h, build: (d, l) => BigServiceWidget(data: d, look: l)),
];

WidgetKind? widgetKindById(String id) {
  for (final k in widgetKinds) {
    if (k.id == id) return k;
  }
  return null;
}
