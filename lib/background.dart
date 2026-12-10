import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'data/database.dart';
import 'features/garage/garage_models.dart';
import 'features/garage/garage_repository.dart';
import 'notifications/reminder_notifier.dart';
import 'services/tracking.dart';
import 'widgets_home/home_widgets.dart';

/// Runs when a drive ends and the app is not open (BackgroundRefresh.kt):
/// saves the finished trips, redraws the home screen widgets and
/// reschedules reminders, then tells Android it is done.
@pragma('vm:entry-point')
Future<void> backgroundRefresh() async {
  WidgetsFlutterBinding.ensureInitialized();
  const done = MethodChannel('car_vitals/background');
  try {
    await runBackgroundRefresh(
      db: AppDatabase(),
      tracking: ChannelTrackingBridge(),
      bridge: ChannelHomeWidgetBridge(),
      painter: FileWidgetPainter(),
      notifier: DeviceReminderNotifier(),
    );
  } catch (e) {
    debugPrint('CarVitals: background refresh failed: $e');
  } finally {
    try {
      await done.invokeMethod<void>('done');
    } catch (_) {}
  }
}

/// The work of [backgroundRefresh], with its parts passed in for tests.
/// Each step is separate: a failed redraw still leaves the trips saved.
Future<void> runBackgroundRefresh({
  required AppDatabase db,
  required TrackingBridge tracking,
  required HomeWidgetBridge bridge,
  required WidgetPainter painter,
  ReminderNotifier? notifier,
  bool closeDatabase = true,
}) async {
  GarageStore? garage;
  HomeWidgetService? widgets;
  try {
    await importTrackingEvents(db, tracking);

    garage = GarageStore(GarageRepository(db));
    final data = await _firstData(garage);

    widgets = HomeWidgetService(db: db, garage: garage, bridge: bridge, painter: painter);
    await widgets.sync();

    if (notifier != null) {
      try {
        await notifier.init(onTap: (_) {});
        final scheduler = ReminderScheduler(notifier)
          ..update(data.notifyInputs,
              nudgeEnabled: data.nudgeEnabled, expiries: data.expiries);
        await scheduler.flush();
        scheduler.dispose();
        await sendMileageMilestones(db, notifier, data.notifyInputs);
      } catch (e) {
        debugPrint('CarVitals: background reschedule failed: $e');
      }
    }
  } finally {
    widgets?.dispose();
    garage?.dispose();
    if (closeDatabase) await db.close();
  }
}

Future<GarageData> _firstData(GarageStore garage) {
  final now = garage.data;
  if (now != null) return Future.value(now);
  final c = Completer<GarageData>();
  void listen() {
    final d = garage.data;
    if (d != null && !c.isCompleted) {
      garage.removeListener(listen);
      c.complete(d);
    }
  }

  garage.addListener(listen);
  return c.future.timeout(const Duration(seconds: 30));
}
