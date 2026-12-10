/// The reminder math, kept free of Flutter and the database so it can be
/// tested on its own. The repository turns database rows into these inputs, and
/// the notification service turns [planNotifications] into scheduled alarms.
///
/// Rules come from DESIGN.md: "Fail safe: manual mileage and date estimates",
/// "Status rules" and "Editable maintenance intervals".
library;

import 'dart:math' as math;

// ---------------------------------------------------------------------------
// Dates. Everything here works on calendar days in local time. Day counts use
// UTC dates so a daylight saving change never makes a day 23 or 25 hours long.
// ---------------------------------------------------------------------------

/// Whole calendar days from [from] to [to] (negative when [to] is earlier).
int calendarDaysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// [date] plus [months] calendar months. The day is clamped to the end of the
/// month, so Jan 31 plus one month is Feb 28 (or 29), never Mar 3.
DateTime addMonths(DateTime date, int months) {
  final totalMonths = date.year * 12 + (date.month - 1) + months;
  final year = totalMonths ~/ 12;
  final month = totalMonths % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, math.min(date.day, lastDay));
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

// ---------------------------------------------------------------------------
// Daily average.
// ---------------------------------------------------------------------------

/// One odometer number and when it was true.
class ReadingPoint {
  const ReadingPoint(this.mileage, this.at, {this.fromService = false});

  final int mileage;
  final DateTime at;

  /// Saved by logging a service, not typed as an odometer reading.
  final bool fromService;
}

/// The readings that still describe the odometer.
///
/// A service record also saves a reading. Logging an old oil change at a lower
/// mileage, dated today, would then look like the newest reading and pull the
/// trip baseline, the average and the "was at" text back to the old number.
/// The baseline is the newest reading that matches [currentMileage] (the car's
/// highest or last typed number). Readings dated after it that do not match
/// are history entries, so they are left out.
List<ReadingPoint> consistentReadings(
  List<ReadingPoint> readings,
  int currentMileage,
) {
  ReadingPoint? baseline;
  for (final r in readings) {
    if (r.mileage != currentMileage) continue;
    if (baseline == null || r.at.isAfter(baseline.at)) baseline = r;
  }
  if (baseline == null) return readings;
  return [
    for (final r in readings)
      if (!r.at.isAfter(baseline.at)) r,
  ];
}

/// The reading that trip miles are added to: the newest one that is a real
/// odometer observation. A logged service usually carries the prefilled typed
/// number, so it only counts when it is higher than every earlier reading.
ReadingPoint? tripBaseline(List<ReadingPoint> readings) {
  final sorted = [...readings]..sort((a, b) => a.at.compareTo(b.at));
  ReadingPoint? baseline;
  var highest = 0;
  for (final r in sorted) {
    if (!r.fromService || r.mileage > highest) baseline = r;
    if (r.mileage > highest) highest = r.mileage;
  }
  return baseline;
}

/// How much a car is driven, learned from its readings.
class DailyAverage {
  const DailyAverage({
    required this.milesPerDay,
    required this.from,
    required this.to,
    required this.stale,
  });

  final double milesPerDay;

  /// The two readings the average was worked out from.
  final ReadingPoint from;
  final ReadingPoint to;

  /// True when the newest reading is old (two monthly nudges were missed).
  /// Estimates then say "may be out of date".
  final bool stale;
}

/// Readings must be at least this far apart to give an average.
const int minAverageSpanDays = 7;

/// The preferred look back window.
const int averageWindowDays = 90;

/// If no reading falls inside the window, an older one up to this far back is
/// used instead, so a car whose owner updates rarely still gets an estimate.
const int averageFallbackDays = 365;

/// More than this is treated as a typing mistake, not real driving.
const double maxPlausibleMilesPerDay = 1000;

/// With no new reading for this long the estimate is marked stale.
const int staleAfterDays = 60;

/// Works out miles per day from [readings], or null when there is not enough
/// to go on (DESIGN.md: at least two readings at least 7 days apart, from
/// roughly the last 90 days).
///
/// The newest reading is paired with the oldest reading from the 90 days
/// before it. If there is none, it is paired with the newest reading that is
/// still at least 7 days older, up to a year back. A car that is not driven
/// gets 0 miles per day. An odometer that went backwards, or an implausible
/// rate, gives null rather than a wrong estimate.
DailyAverage? computeDailyAverage(
  List<ReadingPoint> readings, {
  required DateTime now,
}) {
  if (readings.length < 2) return null;
  final sorted = [...readings]..sort((a, b) {
      final byTime = a.at.compareTo(b.at);
      return byTime != 0 ? byTime : a.mileage.compareTo(b.mileage);
    });
  final latest = sorted.last;

  // Calendar days, so a daylight saving change inside the window does not
  // shave an hour off the span and nudge the rate.
  int gapDays(ReadingPoint r) => calendarDaysBetween(r.at, latest.at);

  final candidates =
      sorted.where((r) => gapDays(r) >= minAverageSpanDays).toList();
  if (candidates.isEmpty) return null;

  ReadingPoint? base;
  // Oldest reading inside the window (candidates are sorted oldest first).
  for (final r in candidates) {
    if (gapDays(r) <= averageWindowDays) {
      base = r;
      break;
    }
  }
  // Otherwise the newest older reading inside the fallback range.
  if (base == null) {
    for (final r in candidates.reversed) {
      if (gapDays(r) <= averageFallbackDays) {
        base = r;
        break;
      }
    }
  }
  if (base == null) return null;

  final miles = latest.mileage - base.mileage;
  if (miles < 0) return null;
  final rate = miles / gapDays(base);
  if (rate > maxPlausibleMilesPerDay) return null;

  return DailyAverage(
    milesPerDay: rate,
    from: base,
    to: latest,
    stale: calendarDaysBetween(latest.at, now) > staleAfterDays,
  );
}

/// The day a car is expected to reach [targetMileage], counting from its
/// newest reading. Null when it is already there, or there is no usable
/// average (none yet, or the car is not being driven).
DateTime? estimateDateForMileage({
  required int targetMileage,
  required int currentMileage,
  required DateTime currentAt,
  required DailyAverage? average,
}) {
  final milesLeft = targetMileage - currentMileage;
  if (milesLeft <= 0 || average == null || average.milesPerDay <= 0) {
    return null;
  }
  final days = (milesLeft / average.milesPerDay).ceil();
  final base = _dateOnly(currentAt);
  return DateTime(base.year, base.month, base.day + days);
}

// ---------------------------------------------------------------------------
// Due items.
// ---------------------------------------------------------------------------

/// Due soon thresholds (DESIGN.md, Status rules).
const int dueSoonMiles = 500;
const int dueSoonDays = 30;

/// Ordered so a bigger index is more urgent.
enum Urgency { ok, dueSoon, overdue }

enum DueKind {
  /// From the car's maintenance schedule, repeating.
  schedule,

  /// A one off reminder the user added.
  custom,
}

/// One service on a car's maintenance schedule.
class IntervalInput {
  const IntervalInput({
    required this.id,
    required this.serviceType,
    this.intervalMiles,
    this.intervalMonths,
    this.enabled = true,
  });

  final int id;
  final String serviceType;
  final int? intervalMiles;
  final int? intervalMonths;
  final bool enabled;
}

/// A logged service, as far as the schedule cares.
class ServiceInput {
  const ServiceInput({
    required this.serviceType,
    required this.date,
    required this.mileage,
  });

  final String serviceType;
  final DateTime date;
  final int mileage;
}

/// A one off reminder: due at a mileage, on a date, or both.
class CustomReminderInput {
  const CustomReminderInput({
    required this.id,
    required this.serviceType,
    this.dueMileage,
    this.dueDate,
  });

  final int id;
  final String serviceType;
  final int? dueMileage;
  final DateTime? dueDate;
}

/// Everything about one car that the reminders depend on.
class VehicleInput {
  const VehicleInput({
    required this.id,
    required this.currentMileage,
    required this.readings,
    required this.intervals,
    required this.services,
    required this.customReminders,
    this.estimatedMileage,
    this.estimatedAt,
  });

  final int id;

  /// The firm (typed) mileage. Overdue comes only from this.
  final int currentMileage;

  /// The trip estimate (Phase 7): the newest typed reading plus calibrated
  /// trip miles since, as of [estimatedAt] (the end of the newest trip).
  /// Used for Due soon and the estimated date, never for Overdue. Ignored
  /// unless it is above [currentMileage].
  final int? estimatedMileage;
  final DateTime? estimatedAt;
  final List<ReadingPoint> readings;
  final List<IntervalInput> intervals;
  final List<ServiceInput> services;
  final List<CustomReminderInput> customReminders;
}

/// When something is due, and how urgent it is.
class DueItem {
  const DueItem({
    required this.kind,
    required this.sourceId,
    required this.vehicleId,
    required this.serviceType,
    required this.urgency,
    this.notLogged = false,
    this.dueMileage,
    this.dueDate,
    this.estimatedDate,
    this.milesLeft,
    this.estimatedMilesLeft,
    this.estimatedReachedOn,
    this.daysLeft,
    this.estimatedDaysLeft,
    this.estimateStale = false,
    this.progress,
    this.lastDone,
    this.interval,
  });

  final DueKind kind;

  /// The interval id (schedule) or reminder id (custom).
  final int sourceId;
  final int vehicleId;
  final String serviceType;
  final Urgency urgency;

  /// A schedule item that has never been logged, so there is no due point.
  /// It gets no status and no notification: guessing when it was last done
  /// would be guessing a fact about the car.
  final bool notLogged;

  final int? dueMileage;

  /// A firm date: from the months interval, or the date the user picked.
  final DateTime? dueDate;

  /// When the car should reach [dueMileage] at its daily average. Always an
  /// estimate, and labeled as one.
  final DateTime? estimatedDate;

  /// Miles from the current mileage to [dueMileage]. Negative when past it.
  final int? milesLeft;

  /// Miles from the trip estimate to [dueMileage], or null without trips.
  /// Zero or less means it is probably due now (never overdue: an estimate).
  final int? estimatedMilesLeft;

  /// The day the trip estimate passed [dueMileage], worked back from the
  /// daily average. Set only when [estimatedMilesLeft] is zero or less.
  final DateTime? estimatedReachedOn;

  /// Days from today to [dueDate]. Negative when past it.
  final int? daysLeft;

  /// Days from today to [estimatedDate].
  final int? estimatedDaysLeft;

  final bool estimateStale;

  /// 0 to 1, how much of the interval has passed. Null hides the bar.
  final double? progress;

  /// The last matching service, for schedule items.
  final ServiceInput? lastDone;

  /// The schedule entry, for schedule items.
  final IntervalInput? interval;

  /// Whichever comes first (DESIGN.md): the earlier of the firm date and the
  /// estimated date.
  DateTime? get effectiveDate {
    if (dueDate == null) return estimatedDate;
    if (estimatedDate == null) return dueDate;
    return estimatedDate!.isBefore(dueDate!) ? estimatedDate : dueDate;
  }

  /// True when the mileage is what runs out first, so rows should show miles.
  bool get milesComeFirst {
    if (milesLeft == null) return false;
    if (daysLeft == null) return true;
    if (estimatedDaysLeft != null) return estimatedDaysLeft! <= daysLeft!;
    // No estimate, so which runs out first is unknown. Show the miles, the
    // usual measure for a car, unless only the date is close.
    final dateClose = daysLeft! <= dueSoonDays;
    final milesClose = milesLeft! <= dueSoonMiles;
    if (dateClose != milesClose) return milesClose;
    if (!dateClose) return true;
    // Both close: compare on the due soon scale, 500 miles against 30 days.
    return milesLeft! / dueSoonMiles <= daysLeft! / dueSoonDays;
  }

  /// Smaller is more urgent, within the same [urgency]. Roughly "days until".
  double get sortKey {
    final keys = <double>[
      if (daysLeft != null) daysLeft!.toDouble(),
      if (estimatedDaysLeft != null) estimatedDaysLeft!.toDouble(),
      if (milesLeft != null) milesLeft! * dueSoonDays / dueSoonMiles,
      if (estimatedMilesLeft != null)
        estimatedMilesLeft! * dueSoonDays / dueSoonMiles,
    ];
    return keys.isEmpty ? double.infinity : keys.reduce(math.min);
  }
}

/// All due items for one car, most urgent first, with its daily average.
class VehicleDue {
  const VehicleDue({
    required this.vehicleId,
    required this.items,
    required this.average,
    required this.latestReading,
  });

  final int vehicleId;
  final List<DueItem> items;
  final DailyAverage? average;
  final ReadingPoint? latestReading;

  /// The most urgent logged item, or null when there is none.
  DueItem? get mostUrgent {
    for (final i in items) {
      if (!i.notLogged) return i;
    }
    return null;
  }

  Urgency get urgency => mostUrgent?.urgency ?? Urgency.ok;
}

String _normalize(String s) => s.trim().toLowerCase();

int compareDue(DueItem a, DueItem b) {
  if (a.notLogged != b.notLogged) return a.notLogged ? 1 : -1;
  final byUrgency = b.urgency.index.compareTo(a.urgency.index);
  if (byUrgency != 0) return byUrgency;
  final byKey = a.sortKey.compareTo(b.sortKey);
  if (byKey != 0) return byKey;
  return a.serviceType.compareTo(b.serviceType);
}

/// Works out every due item for one car.
VehicleDue computeVehicleDue(VehicleInput car, {required DateTime now}) {
  ReadingPoint? latest;
  for (final r in car.readings) {
    if (latest == null || r.at.isAfter(latest.at)) latest = r;
  }
  // The mileage was true at the newest reading. Without one, assume today.
  final currentAt = latest?.at ?? now;

  // Trips (Phase 7) move the estimate on from the typed number. They also
  // count as one more, newest point for the daily average, so the date
  // estimates stay current without typing.
  final est = car.estimatedMileage;
  final estAt = car.estimatedAt;
  final hasEstimate = est != null &&
      estAt != null &&
      est > car.currentMileage &&
      !estAt.isBefore(currentAt);
  final average = computeDailyAverage(
    [...car.readings, if (hasEstimate) ReadingPoint(est, estAt)],
    now: now,
  );
  final baseMileage = hasEstimate ? est : car.currentMileage;
  final baseAt = hasEstimate ? estAt : currentAt;

  DueItem build({
    required DueKind kind,
    required int sourceId,
    required String serviceType,
    int? dueMileage,
    DateTime? dueDate,
    ServiceInput? lastDone,
    IntervalInput? interval,
  }) {
    final milesLeft =
        dueMileage == null ? null : dueMileage - car.currentMileage;
    final estimatedMilesLeft =
        dueMileage == null || !hasEstimate ? null : dueMileage - baseMileage;
    DateTime? reachedOn;
    if (estimatedMilesLeft != null && estimatedMilesLeft <= 0) {
      final rate = average?.milesPerDay ?? 0;
      final back = rate > 0 ? (-estimatedMilesLeft / rate).floor() : 0;
      final day = _dateOnly(baseAt);
      reachedOn = DateTime(day.year, day.month, day.day - back);
    }
    final daysLeft =
        dueDate == null ? null : calendarDaysBetween(now, dueDate);
    final estimated = dueMileage == null
        ? null
        : estimateDateForMileage(
            targetMileage: dueMileage,
            currentMileage: baseMileage,
            currentAt: baseAt,
            average: average,
          );
    final estimatedDaysLeft =
        estimated == null ? null : calendarDaysBetween(now, estimated);

    // Overdue only from firm facts: the typed mileage or a real date. An
    // estimate alone never makes something overdue, only due soon.
    final overdue = (milesLeft != null && milesLeft <= 0) ||
        (daysLeft != null && daysLeft < 0);
    final soon = (milesLeft != null && milesLeft <= dueSoonMiles) ||
        (estimatedMilesLeft != null && estimatedMilesLeft <= dueSoonMiles) ||
        (daysLeft != null && daysLeft <= dueSoonDays) ||
        (estimatedDaysLeft != null && estimatedDaysLeft <= dueSoonDays);

    double? progress;
    if (lastDone != null && interval != null) {
      if (interval.intervalMiles != null && interval.intervalMiles! > 0) {
        progress = (baseMileage - lastDone.mileage) /
            interval.intervalMiles!;
      } else if (dueDate != null) {
        final span = calendarDaysBetween(lastDone.date, dueDate);
        if (span > 0) {
          progress = calendarDaysBetween(lastDone.date, now) / span;
        }
      }
      progress = progress?.clamp(0.0, 1.0).toDouble();
    }

    return DueItem(
      kind: kind,
      sourceId: sourceId,
      vehicleId: car.id,
      serviceType: serviceType,
      urgency: overdue
          ? Urgency.overdue
          : soon
              ? Urgency.dueSoon
              : Urgency.ok,
      dueMileage: dueMileage,
      dueDate: dueDate,
      estimatedDate: estimated,
      milesLeft: milesLeft,
      estimatedMilesLeft: estimatedMilesLeft,
      estimatedReachedOn: reachedOn,
      daysLeft: daysLeft,
      estimatedDaysLeft: estimatedDaysLeft,
      estimateStale: estimated != null && (average?.stale ?? false),
      progress: progress,
      lastDone: lastDone,
      interval: interval,
    );
  }

  final items = <DueItem>[];

  for (final interval in car.intervals) {
    if (!interval.enabled) continue;
    if (interval.intervalMiles == null && interval.intervalMonths == null) {
      continue;
    }
    // The most recent matching service. On the same day, the higher mileage.
    ServiceInput? last;
    for (final s in car.services) {
      if (_normalize(s.serviceType) != _normalize(interval.serviceType)) {
        continue;
      }
      if (last == null ||
          s.date.isAfter(last.date) ||
          (s.date.isAtSameMomentAs(last.date) && s.mileage > last.mileage)) {
        last = s;
      }
    }
    if (last == null) {
      items.add(DueItem(
        kind: DueKind.schedule,
        sourceId: interval.id,
        vehicleId: car.id,
        serviceType: interval.serviceType,
        urgency: Urgency.ok,
        notLogged: true,
        interval: interval,
      ));
      continue;
    }
    items.add(build(
      kind: DueKind.schedule,
      sourceId: interval.id,
      serviceType: interval.serviceType,
      dueMileage: interval.intervalMiles == null
          ? null
          : last.mileage + interval.intervalMiles!,
      dueDate: interval.intervalMonths == null
          ? null
          : addMonths(_dateOnly(last.date), interval.intervalMonths!),
      lastDone: last,
      interval: interval,
    ));
  }

  for (final r in car.customReminders) {
    if (r.dueMileage == null && r.dueDate == null) continue;
    items.add(build(
      kind: DueKind.custom,
      sourceId: r.id,
      serviceType: r.serviceType,
      dueMileage: r.dueMileage,
      dueDate: r.dueDate == null ? null : _dateOnly(r.dueDate!),
    ));
  }

  items.sort(compareDue);
  return VehicleDue(
    vehicleId: car.id,
    items: items,
    average: average,
    latestReading: latest,
  );
}

/// Shows what a new interval would do before it is saved (DESIGN.md: "Next
/// oil change moves from 51,000 mi to 53,000 mi"). Due points are counted from
/// the last time the service was done, not from today.
({int? fromMileage, int? toMileage, DateTime? fromDate, DateTime? toDate})
    previewIntervalChange({
  required ServiceInput? lastDone,
  required int? oldMiles,
  required int? oldMonths,
  required int? newMiles,
  required int? newMonths,
}) {
  if (lastDone == null) {
    return (fromMileage: null, toMileage: null, fromDate: null, toDate: null);
  }
  final base = _dateOnly(lastDone.date);
  return (
    fromMileage: oldMiles == null ? null : lastDone.mileage + oldMiles,
    toMileage: newMiles == null ? null : lastDone.mileage + newMiles,
    fromDate: oldMonths == null ? null : addMonths(base, oldMonths),
    toDate: newMonths == null ? null : addMonths(base, newMonths),
  );
}

// ---------------------------------------------------------------------------
// Notification plan.
// ---------------------------------------------------------------------------

/// What a notification is about, for the tap action.
enum NotificationTarget { vehicle, updateMileage, glovebox }

/// A Glovebox paper with an expiry date.
class ExpiryInput {
  const ExpiryInput({
    required this.title,
    required this.date,
    this.vehicleId,
    this.carName,
  });

  final String title;
  final DateTime date;

  /// Null for a paper not tied to one car.
  final int? vehicleId;
  final String? carName;
}

/// A Glovebox paper gets a heads up this many days before it expires.
const int expiryLeadDays = 30;

class PlannedNotification {
  const PlannedNotification({
    required this.at,
    required this.title,
    required this.body,
    required this.vehicleId,
    required this.target,
  });

  /// Local wall clock time.
  final DateTime at;
  final String title;
  final String body;
  final int vehicleId;
  final NotificationTarget target;

  String get payload => '${target.name}:$vehicleId';

  @override
  String toString() => 'PlannedNotification($at, $title, $body)';
}

/// Reminders go out in the morning, nudges a little later.
const int reminderHour = 9;
const int nudgeHour = 10;

/// A firm date also gets a heads up this many days before.
const int firmDateLeadDays = 7;

/// An estimated date gets its heads up this many days before ("a week or two").
const int estimateLeadDays = 10;

/// How long after trips pass a due mileage the "probably due now" notice
/// keeps being planned.
const int reachedNoticeDays = 1;

/// The monthly "Update your mileage?" nudge.
const int nudgeEveryDays = 30;

/// Android keeps at most about 500 alarms per app. Stay well under.
const int maxPlannedNotifications = 200;

/// A car the notification plan covers.
class VehicleNotifyInput {
  const VehicleNotifyInput({
    required this.name,
    required this.due,
    required this.manualMileage,
  });

  /// Short name for the text, for example "Rogue".
  final String name;
  final VehicleDue due;

  /// True for cars in manual mileage mode, which get the monthly nudge.
  final bool manualMileage;
}

String _miles(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '$b mi';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
String _day(DateTime d) => '${_months[d.month - 1]} ${d.day}';

/// Every notification that should be scheduled right now, soonest first. The
/// plan is rebuilt from scratch after every change, so it never goes stale:
/// the service cancels everything and schedules exactly this list.
///
/// - A firm due date: a heads up 7 days before and one on the day, at 9:00.
/// - An estimated date (from miles): one heads up 10 days before, or on the
///   day if that is already past. Worded as an estimate. Nothing once the
///   typed mileage has reached the due mileage, since the app already shows it
///   as overdue the moment it is typed.
/// - Overdue items and never logged items: nothing.
/// - Cars in manual mode: "Update your mileage?" every 30 days after the
///   newest reading, the next two times, when [nudgeEnabled].
List<PlannedNotification> planNotifications({
  required List<VehicleNotifyInput> vehicles,
  required DateTime now,
  required bool nudgeEnabled,
  List<ExpiryInput> expiries = const [],
}) {
  final plan = <PlannedNotification>[];
  DateTime at(DateTime day, int hour) =>
      DateTime(day.year, day.month, day.day, hour);
  void add(DateTime when, String title, String body, int vehicleId,
      NotificationTarget target) {
    if (!when.isAfter(now)) return;
    plan.add(PlannedNotification(
      at: when,
      title: title,
      body: body,
      vehicleId: vehicleId,
      target: target,
    ));
  }

  for (final car in vehicles) {
    final id = car.due.vehicleId;
    for (final item in car.due.items) {
      // Already overdue: the app shows it in red. Notifying again on every
      // resync would nag, and the earlier heads ups have already gone out.
      if (item.notLogged || item.urgency == Urgency.overdue) continue;

      final due = item.dueDate;
      if (due != null && (item.daysLeft ?? -1) >= 0) {
        final milesPart =
            item.dueMileage == null ? '' : ' or at ${_miles(item.dueMileage!)}';
        add(
          at(DateTime(due.year, due.month, due.day - firmDateLeadDays),
              reminderHour),
          '${item.serviceType} due in a week',
          '${car.name}: due ${_day(due)}$milesPart, whichever comes first.',
          id,
          NotificationTarget.vehicle,
        );
        add(
          at(due, reminderHour),
          '${item.serviceType} due today',
          '${car.name}: due ${_day(due)}$milesPart, whichever comes first.',
          id,
          NotificationTarget.vehicle,
        );
      }

      final est = item.estimatedDate;
      if (est != null && (item.milesLeft ?? 0) > 0) {
        final body = '${car.name}: probably due around ${_day(est)}, '
            'at ${_miles(item.dueMileage!)}. This is an estimate from how '
            'much you drive.';
        final early = at(
          DateTime(est.year, est.month, est.day - estimateLeadDays),
          reminderHour,
        );
        final title = '${item.serviceType} is probably due soon';
        if (early.isAfter(now)) {
          add(early, title, body, id, NotificationTarget.vehicle);
        } else {
          add(at(est, reminderHour), title, body, id,
              NotificationTarget.vehicle);
        }
      }

      // Trips say it has probably passed its mileage, while the typed number
      // has not. One notice at the next 9:00, for a couple of days after the
      // estimate crossed, then quiet (it never becomes Overdue on its own).
      final reached = item.estimatedReachedOn;
      if (reached != null &&
          (item.milesLeft ?? 0) > 0 &&
          calendarDaysBetween(reached, now) <= reachedNoticeDays) {
        final today9 = at(now, reminderHour);
        final when = today9.isAfter(now)
            ? today9
            : at(DateTime(now.year, now.month, now.day + 1), reminderHour);
        add(
          when,
          '${item.serviceType} is probably due now',
          '${car.name} has probably reached ${_miles(item.dueMileage!)}, '
              'going by recorded trips. Check the odometer.',
          id,
          NotificationTarget.vehicle,
        );
      }
    }

    final latest = car.due.latestReading;
    if (nudgeEnabled && car.manualMileage && latest != null) {
      final base = _dateOnly(latest.at);
      var scheduled = 0;
      for (var k = 1; scheduled < 2 && k < 1000; k++) {
        final when = at(
          DateTime(base.year, base.month, base.day + nudgeEveryDays * k),
          nudgeHour,
        );
        if (!when.isAfter(now)) continue;
        add(
          when,
          'Update your mileage?',
          '${car.name} was at ${_miles(latest.mileage)} on ${_day(latest.at)}. '
              'A fresh number keeps reminders on time.',
          id,
          NotificationTarget.updateMileage,
        );
        scheduled++;
      }
    }
  }

  for (final e in expiries) {
    final who = e.carName == null ? '' : '${e.carName}: ';
    final d = e.date;
    add(
      at(DateTime(d.year, d.month, d.day - expiryLeadDays), reminderHour),
      '${e.title} expires in 30 days',
      '${who}expires ${_day(d)}. Open the Glovebox to update it.',
      e.vehicleId ?? 0,
      NotificationTarget.glovebox,
    );
    add(
      at(d, reminderHour),
      '${e.title} expires today',
      '${who}expires ${_day(d)}. Open the Glovebox to update it.',
      e.vehicleId ?? 0,
      NotificationTarget.glovebox,
    );
  }

  plan.sort((a, b) => a.at.compareTo(b.at));
  return plan.length > maxPlannedNotifications
      ? plan.sublist(0, maxPlannedNotifications)
      : plan;
}

// ---------------------------------------------------------------------------
// Oil change countdown.
// ---------------------------------------------------------------------------

/// The oil change gets a notification as the miles left fall past each of
/// these: a first heads up, a second, and a last one.
const List<int> oilMilestones = [250, 100, 25];
const String oilChangeType = 'Oil change';

/// One countdown notification to show now. [key] is remembered (as a setting)
/// with [threshold], so each step is sent once per oil change.
class MilestoneAlert {
  const MilestoneAlert({
    required this.key,
    required this.threshold,
    required this.title,
    required this.body,
    required this.vehicleId,
  });

  final String key;
  final int threshold;
  final String title;
  final String body;
  final int vehicleId;

  String get payload => '${NotificationTarget.vehicle.name}:$vehicleId';
}

/// The countdown steps passed since the last ones sent. Miles only change
/// when a reading is typed or a drive is saved, and both run this, so a step
/// is caught when it happens. When several steps are passed at once (a long
/// drive, or a reading typed after weeks), only the lowest is sent. [sent]
/// maps a key to the lowest step already sent for it. A new oil change moves
/// the due mileage, which makes a new key, so the countdown starts again.
List<MilestoneAlert> milestoneAlerts({
  required List<VehicleNotifyInput> vehicles,
  required Map<String, int> sent,
}) {
  final out = <MilestoneAlert>[];
  for (final car in vehicles) {
    for (final item in car.due.items) {
      if (item.serviceType != oilChangeType || item.notLogged) continue;
      final due = item.dueMileage;
      final typed = item.milesLeft;
      if (due == null || typed == null) continue;
      final est = item.estimatedMilesLeft;
      final fromTrips = est != null && est < typed;
      final left = fromTrips ? est : typed;
      // At or past it: the due and overdue notices take over.
      if (left <= 0) continue;
      final passed = oilMilestones.where((m) => left <= m).toList();
      if (passed.isEmpty) continue;
      final step = passed.reduce((a, b) => a < b ? a : b);
      final key = 'milestone.${item.vehicleId}.${item.sourceId}.$due';
      final before = sent[key];
      if (before != null && before <= step) continue;
      final last = step == oilMilestones.reduce((a, b) => a < b ? a : b);
      out.add(MilestoneAlert(
        key: key,
        threshold: step,
        vehicleId: item.vehicleId,
        title: '${car.name}: oil change in ${fromTrips ? '~' : ''}${_miles(left)}',
        body: '${last ? 'Last reminder. ' : ''}The next oil change is due at '
            '${_miles(due)}.${fromTrips ? ' Miles are estimated from recorded '
                'trips, so check the odometer.' : ''}',
      ));
    }
  }
  return out;
}
