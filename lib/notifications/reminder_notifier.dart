import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/database.dart';
import '../logic/reminder_engine.dart';

/// Shows and schedules the app's notifications. An interface so tests can
/// record the plan instead of talking to Android.
abstract class ReminderNotifier {
  /// Sets up the plugin. [onTap] gets the payload of a tapped notification.
  /// Returns the payload of the notification that launched the app, if any.
  Future<String?> init({required void Function(String payload) onTap});

  /// Whether the app may post notifications (Android 13 and newer ask).
  Future<bool> areEnabled();

  /// Shows the system prompt. Returns whether notifications are now allowed.
  Future<bool> requestPermission();

  /// Replaces every scheduled notification with [plan].
  Future<void> apply(List<PlannedNotification> plan);

  /// Shows a notification now, for a new recall. [id] is stable per car, so
  /// a later one replaces the earlier one instead of stacking up.
  Future<void> showRecallAlert({
    required int id,
    required String title,
    required String body,
    required String payload,
  });

  /// Shows a service notification now, for the oil change countdown.
  Future<void> showServiceAlert({
    required int id,
    required String title,
    required String body,
    required String payload,
  });

  /// Schedules a test notification [delay] from now, through the same path
  /// as real reminders, so it proves alarms fire with the screen off.
  Future<void> scheduleTest(Duration delay);
}

/// A stable id for a planned notification. Dart's String.hashCode can change
/// between runs, so this is FNV-1a. A stable id means a rescheduled reminder
/// replaces its own earlier copy instead of stacking up.
int notificationIdFor(PlannedNotification n) =>
    stableNotificationId('${n.payload}|${n.title}|${n.at.toIso8601String()}');

/// The same hash for any text, such as a countdown key.
int stableNotificationId(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  // Positive 31 bit, and never 0 (reserved below for the test notification).
  return (hash & 0x7fffffff) | 1;
}

/// The real thing, using flutter_local_notifications.
class DeviceReminderNotifier implements ReminderNotifier {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _testId = 2;

  static const AndroidNotificationDetails _reminderChannel =
      AndroidNotificationDetails(
    'service_reminders',
    'Service reminders',
    channelDescription: 'When a service is due or due soon.',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const AndroidNotificationDetails _mileageChannel =
      AndroidNotificationDetails(
    'mileage_updates',
    'Mileage updates',
    channelDescription: 'The monthly "Update your mileage?" nudge.',
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<String?> init({required void Function(String payload) onTap}) async {
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (e) {
      // An unknown zone name: times would be off by the UTC offset, so say so
      // in the log rather than fail. tz.local stays UTC.
      debugPrint('CarVitals: could not set the time zone: $e');
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_launcher_monochrome'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) onTap(payload);
      },
    );

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      return launch!.notificationResponse?.payload;
    }
    return null;
  }

  @override
  Future<bool> areEnabled() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<void> apply(List<PlannedNotification> plan) async {
    // Pending only, so a notification already in the tray stays there. The
    // test notification is left alone so a resync in its minute cannot
    // silently cancel it. Reading the pending list from Android (rather than
    // remembering ids) also clears alarms left by an earlier run of the app.
    for (final pending in await _plugin.pendingNotificationRequests()) {
      if (pending.id != _testId) await _plugin.cancel(id: pending.id);
    }
    for (final n in plan) {
      await _plugin.zonedSchedule(
        id: notificationIdFor(n),
        scheduledDate: tz.TZDateTime(
          tz.local,
          n.at.year,
          n.at.month,
          n.at.day,
          n.at.hour,
          n.at.minute,
        ),
        notificationDetails: NotificationDetails(
          android: n.target == NotificationTarget.updateMileage
              ? _mileageChannel
              : _reminderChannel,
        ),
        // Inexact needs no special permission and still fires in Doze. A
        // service reminder does not need to-the-minute timing.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: n.title,
        body: n.body,
        payload: n.payload,
      );
    }
  }

  static const AndroidNotificationDetails _recallChannel =
      AndroidNotificationDetails(
    'recalls',
    'Recalls',
    channelDescription: 'A new safety recall for one of your cars.',
    importance: Importance.high,
    priority: Priority.high,
  );

  @override
  Future<void> showRecallAlert({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    if (!await areEnabled()) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: _recallChannel),
      payload: payload,
    );
  }

  @override
  Future<void> showServiceAlert({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    if (!await areEnabled()) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: _reminderChannel),
      payload: payload,
    );
  }

  @override
  Future<void> scheduleTest(Duration delay) => _plugin.zonedSchedule(
        id: _testId,
        scheduledDate: tz.TZDateTime.now(tz.local).add(delay),
        notificationDetails:
            const NotificationDetails(android: _reminderChannel),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'CarVitals test',
        body: 'Reminders can reach you. This one was scheduled '
            '${delay.inMinutes} minute${delay.inMinutes == 1 ? '' : 's'} ago.',
      );
}

/// Keeps the scheduled notifications in step with the data. Every change
/// rebuilds the whole plan (see `planNotifications`) and, if it differs from
/// the last one applied, replaces what is scheduled.
class ReminderScheduler {
  ReminderScheduler(this._notifier, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final ReminderNotifier _notifier;
  final DateTime Function() _clock;
  Timer? _debounce;
  String? _lastSignature;
  List<VehicleNotifyInput>? _pending;
  bool _pendingNudge = true;
  List<ExpiryInput> _pendingExpiries = const [];

  /// Coalesces a burst of changes (a save writes several tables) into one
  /// reschedule.
  static const Duration debounce = Duration(milliseconds: 400);

  void update(
    List<VehicleNotifyInput> vehicles, {
    required bool nudgeEnabled,
    List<ExpiryInput> expiries = const [],
  }) {
    _pendingExpiries = expiries;
    _pending = vehicles;
    _pendingNudge = nudgeEnabled;
    _debounce?.cancel();
    _debounce = Timer(debounce, flush);
  }

  /// Applies the latest data now. Public so tests need not wait.
  Future<void> flush() async {
    _debounce?.cancel();
    final vehicles = _pending;
    if (vehicles == null) return;
    final plan = planNotifications(
      vehicles: vehicles,
      now: _clock(),
      nudgeEnabled: _pendingNudge,
      expiries: _pendingExpiries,
    );
    // Includes the text, so renaming a car updates notifications already
    // scheduled.
    final signature = plan
        .map((n) =>
            '${notificationIdFor(n)}|${n.at.toIso8601String()}|${n.body}')
        .join(';');
    if (signature == _lastSignature) return;
    _lastSignature = signature;
    try {
      await _notifier.apply(plan);
    } catch (e) {
      // Never let a scheduling failure break the app. Next change retries.
      _lastSignature = null;
      debugPrint('CarVitals: scheduling notifications failed: $e');
    }
  }

  void dispose() => _debounce?.cancel();
}

/// Sends the oil change countdown steps passed since last time, and
/// remembers them. Never throws: a notification must not break a save.
Future<int> sendMileageMilestones(
  AppDatabase db,
  ReminderNotifier notifier,
  List<VehicleNotifyInput> vehicles,
) async {
  try {
    final raw = await db.settingsWithPrefix('milestone.');
    final sent = <String, int>{};
    for (final e in raw.entries) {
      final v = int.tryParse(e.value);
      if (v != null) sent[e.key] = v;
    }
    final alerts = milestoneAlerts(vehicles: vehicles, sent: sent);
    for (final a in alerts) {
      // Remember first: if showing fails, it is not retried on every change.
      await db.setSetting(a.key, '${a.threshold}');
      await notifier.showServiceAlert(
        id: stableNotificationId(a.key),
        title: a.title,
        body: a.body,
        payload: a.payload,
      );
    }
    return alerts.length;
  } catch (e) {
    debugPrint('CarVitals: oil change countdown failed: $e');
    return 0;
  }
}
