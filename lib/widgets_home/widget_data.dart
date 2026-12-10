import 'package:intl/intl.dart';

import '../features/garage/formatters.dart';
import '../features/garage/garage_models.dart';
import '../logic/reminder_engine.dart';
import '../ui/theme/app_theme.dart';

/// One ring in Service health: a service and how much of its interval is used.
class HealthRing {
  const HealthRing(this.label, this.percent, this.status);

  final String label;

  /// 0 to 100, the share of the interval used.
  final int percent;
  final VehicleStatus status;
}

/// One row of the Checklist widget.
enum CheckState { done, dueSoon, later }

class CheckRow {
  const CheckRow(this.name, this.state, this.value);

  final String name;
  final CheckState state;
  final String? value;
}

/// One past service on the timeline.
class TimelineDot {
  const TimelineDot(this.month, this.mileage);

  final String month;
  final String mileage;
}

/// Everything the widgets in `docs/WIDGETS.md` show for one car, worked out
/// once from the car's summary. Values the app cannot know are null, so a
/// widget shows its empty state instead of a guess.
class WidgetData {
  const WidgetData({
    required this.model,
    required this.statusWord,
    required this.status,
    required this.mileage,
    required this.mileageEstimated,
    required this.photoPath,
    required this.photoIsCutout,
    required this.openRecalls,
    required this.trackingOn,
    this.first,
    this.progress,
    this.health = const [],
    this.countdownDays,
    this.countdownDate,
    this.countdownLabel,
    this.countdownProgress,
    this.spentThisYear,
    this.spentChange,
    this.monthBars = const [],
    this.monthLetters = const [],
    this.todayMiles = 0,
    this.todayTrips = 0,
    this.todaySegments = const [],
    this.streakCells = const [],
    this.daysDrivenThisMonth = 0,
    this.milesThisMonth = 0,
    this.checklist = const [],
    this.timeline = const [],
    this.timelineNext,
    this.timelineInterval,
    this.costPerMile,
    this.costDetail,
    this.bigMilesLeft,
    this.bigTarget,
    this.bigProgress,
    this.bigNote,
    this.parkedAt,
    this.parkedAgo,
    this.mapPath,
  });

  final String model;

  /// "All good", "Due soon", "Overdue" or "Recall" (the most urgent wins).
  final String statusWord;
  final VehicleStatus status;
  final int mileage;
  final bool mileageEstimated;
  final String? photoPath;
  final bool photoIsCutout;
  final int openRecalls;
  final bool trackingOn;

  /// The closest logged reminder, and how much of its interval has passed.
  final ReminderSummary? first;
  final double? progress;

  final List<HealthRing> health;

  final int? countdownDays;
  final DateTime? countdownDate;
  final String? countdownLabel;
  final double? countdownProgress;

  final double? spentThisYear;

  /// Percent change against last year, negative when lower. Null without
  /// last year's records.
  final int? spentChange;

  /// Spending for the last six months, oldest first, and their letters.
  final List<double> monthBars;
  final List<String> monthLetters;

  final double todayMiles;
  final int todayTrips;

  /// Each today trip as (start, end) shares of the day from 6 AM to now.
  final List<(double, double)> todaySegments;

  /// 28 days, Monday first, oldest first. -1 future, 0 none, 1 under 10
  /// miles, 2 ten or more, 3 today.
  final List<int> streakCells;
  final int daysDrivenThisMonth;
  final double milesThisMonth;

  final List<CheckRow> checklist;
  final List<TimelineDot> timeline;
  final String? timelineNext;
  final String? timelineInterval;

  final double? costPerMile;
  final String? costDetail;

  final int? bigMilesLeft;
  final int? bigTarget;
  final double? bigProgress;
  final String? bigNote;

  final DateTime? parkedAt;
  final String? parkedAgo;

  /// A picture of the real Google map around the parking spot, centred on
  /// it. Null draws the placeholder map.
  final String? mapPath;

  /// "Oil change" or whatever the closest reminder is.
  String? get service => first?.service;

  /// Miles to the closest reminder, from the trip estimate when there is
  /// one. Null when the closest reminder goes by date or was never logged.
  int? get firstMilesLeft => milesLeftOf(first);

  /// True when [firstMilesLeft] comes from recorded trips (an estimate).
  bool get firstMilesEstimated => first?.item?.estimatedMilesLeft != null;

  /// The closest reminder in a few words: "750 mi", "~750 mi", "300 mi over",
  /// "Probably due now" or "Jun 1".
  String? get firstShort => first == null ? null : shortDueValue(first!);
  /// How urgent the closest reminder is, or null without one.
  VehicleStatus? get firstStatus {
    final r = first;
    if (r == null) return null;
    final u = r.item?.urgency;
    if (u == Urgency.overdue) return VehicleStatus.overdue;
    if (u == Urgency.dueSoon || r.isWarning) return VehicleStatus.dueSoon;
    return VehicleStatus.allCaughtUp;
  }

  factory WidgetData.from(VehicleSummary v, {DateTime? now, String? mapPath}) {
    final today = now ?? DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final logged = [
      for (final r in v.reminders)
        if (r.item?.notLogged != true) r,
    ];
    final first = logged.isEmpty ? null : logged.first;
    final recalls = v.openRecalls.length;
    final word = recalls > 0
        ? 'Recall'
        : switch (v.status) {
            VehicleStatus.overdue => 'Overdue',
            VehicleStatus.dueSoon => 'Due soon',
            VehicleStatus.allCaughtUp => 'All good',
          };

    VehicleStatus statusOf(ReminderSummary r) {
      final u = r.item?.urgency;
      return u == Urgency.overdue
          ? VehicleStatus.overdue
          : (u == Urgency.dueSoon || r.isWarning)
              ? VehicleStatus.dueSoon
              : VehicleStatus.allCaughtUp;
    }

    // Service health: up to four logged services with a progress.
    final health = [
      for (final r in logged)
        if (r.item?.progress != null)
          HealthRing(
            r.service,
            ((r.item!.progress!.clamp(0, 1)) * 100).round(),
            statusOf(r),
          ),
    ].take(4).toList();

    // Countdown: the closest reminder with a date.
    int? days;
    DateTime? daysDate;
    String? daysLabel;
    double? daysProgress;
    for (final r in logged) {
      final d = r.item?.effectiveDate;
      if (d != null) {
        daysDate = DateTime(d.year, d.month, d.day);
        days = daysDate.difference(day).inDays;
        daysLabel = r.service;
        daysProgress = r.item?.progress;
        break;
      }
    }

    // Spending.
    final records = v.records;
    double sumYear(int year) => records
        .where((r) => r.date.year == year && r.cost != null)
        .fold(0.0, (a, r) => a + r.cost!);
    final thisYear = sumYear(today.year);
    final lastYear = sumYear(today.year - 1);
    final change = lastYear > 0
        ? (((thisYear - lastYear) / lastYear) * 100).round()
        : null;
    final bars = <double>[];
    final letters = <String>[];
    for (var i = 5; i >= 0; i--) {
      final m = DateTime(today.year, today.month - i);
      bars.add(
        records
            .where((r) => r.date.year == m.year && r.date.month == m.month && r.cost != null)
            .fold(0.0, (a, r) => a + r.cost!),
      );
      letters.add(DateFormat('MMM', 'en_US').format(m).substring(0, 1));
    }

    // Trips. Test trips never count. Miles use the car's GPS correction.
    final trips = [for (final t in v.trips) if (!t.isTest) t];
    double milesOf(Iterable<dynamic> ts) => ts.fold(
      0.0,
      (a, t) => a + (t.rawMiles as double) * v.row.gpsCalibration,
    );
    bool sameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;
    final todays = [for (final t in trips) if (sameDay(t.startedAt, today)) t];
    final dayStart = DateTime(today.year, today.month, today.day, 6);
    final spanMs = today.difference(dayStart).inMilliseconds;
    final segments = <(double, double)>[];
    if (spanMs > 0) {
      for (final t in todays) {
        final a = (t.startedAt.difference(dayStart).inMilliseconds / spanMs).clamp(0.0, 1.0);
        final b = (t.endedAt.difference(dayStart).inMilliseconds / spanMs).clamp(0.0, 1.0);
        if (b > a) segments.add((a, b));
      }
    }

    // Streak: four weeks, Monday first, ending with this week.
    final monday = day.subtract(Duration(days: day.weekday - 1));
    final gridStart = monday.subtract(const Duration(days: 21));
    final cells = <int>[];
    for (var i = 0; i < 28; i++) {
      final d = gridStart.add(Duration(days: i));
      if (d.isAfter(day)) {
        cells.add(-1);
      } else {
        final mi = milesOf([for (final t in trips) if (sameDay(t.startedAt, d)) t]);
        cells.add(sameDay(d, day) ? 3 : mi <= 0 ? 0 : mi < 10 ? 1 : 2);
      }
    }
    final monthTrips = [
      for (final t in trips)
        if (t.startedAt.year == today.year && t.startedAt.month == today.month) t,
    ];
    final daysDriven = {for (final t in monthTrips) t.startedAt.day}.length;

    // Checklist: the most recently done service that is not due, then the two
    // closest to due.
    final due = logged.take(2).toList();
    ReminderSummary? done;
    DateTime? doneAt;
    for (final r in logged.skip(2)) {
      final d = r.item?.lastDone?.date;
      if (d != null && (doneAt == null || d.isAfter(doneAt))) {
        done = r;
        doneAt = d;
      }
    }
    final checklist = [
      if (done != null) CheckRow(done.service, CheckState.done, null),
      for (var i = 0; i < due.length; i++)
        CheckRow(
          due[i].service,
          statusOf(due[i]) == VehicleStatus.allCaughtUp ? CheckState.later : CheckState.dueSoon,
          shortDueValue(due[i], now: today),
        ),
    ];

    // Timeline: the last three records of the closest service, then its next
    // due mileage.
    final timeline = <TimelineDot>[];
    String? next;
    String? interval;
    if (first != null) {
      final same = [
        for (final r in records)
          if (r.title.toLowerCase() == first.service.toLowerCase()) r,
      ]..sort((a, b) => a.date.compareTo(b.date));
      for (final r in same.skip(same.length > 3 ? same.length - 3 : 0)) {
        timeline.add(TimelineDot(
          DateFormat('MMM', 'en_US').format(r.date),
          NumberFormat('#,###', 'en_US').format(r.mileage),
        ));
      }
      final dm = first.item?.dueMileage;
      if (dm != null) next = NumberFormat('#,###', 'en_US').format(dm);
      final iv = first.item?.interval;
      if (iv != null) {
        final parts = [
          if (iv.intervalMiles != null) '${NumberFormat('#,###', 'en_US').format(iv.intervalMiles)} mi',
          if (iv.intervalMonths != null) '${iv.intervalMonths} months',
        ];
        if (parts.isNotEmpty) interval = 'Every ${parts.join(' or ')}';
      }
    }

    // Cost per mile: this year's spending over the miles driven this year,
    // which the app only knows as the daily average times the days so far.
    double? cpm;
    String? cpmDetail;
    final avg = v.due.average;
    if (avg != null && thisYear > 0) {
      final miles = avg.milesPerDay * day.difference(DateTime(today.year)).inDays.clamp(1, 366);
      if (miles >= 100) {
        cpm = thisYear / miles;
        cpmDetail = '\$${NumberFormat('#,###', 'en_US').format(thisYear.round())} over ~${NumberFormat('#,###', 'en_US').format(miles.round())} mi';
      }
    }

    // Next big service: a reminder the user added at a mileage.
    ReminderSummary? big;
    for (final r in logged) {
      final it = r.item;
      if (it != null && it.kind == DueKind.custom && it.dueMileage != null) {
        big = r;
        break;
      }
    }
    final parked = v.lastParked;
    String? ago;
    if (parked != null) {
      final m = today.difference(parked.parkedAt).inMinutes;
      ago = m < 60 ? '$m min ago' : m < 60 * 24 ? '${m ~/ 60} h ago' : '${m ~/ (60 * 24)} d ago';
    }

    return WidgetData(
      model: v.shortName,
      statusWord: word,
      status: recalls > 0 ? VehicleStatus.overdue : v.status,
      mileage: v.estimatedMileage ?? v.row.currentMileage,
      mileageEstimated: v.estimatedMileage != null,
      photoPath: v.row.photoCutoutPath ?? v.row.photoOriginalPath,
      photoIsCutout: v.row.photoCutoutPath != null,
      openRecalls: recalls,
      trackingOn: v.row.trackingMode == 'bluetooth',
      first: first,
      progress: first?.item?.progress,
      health: health,
      countdownDays: days,
      countdownDate: daysDate,
      countdownLabel: daysLabel,
      countdownProgress: daysProgress,
      spentThisYear: thisYear > 0 ? thisYear : null,
      spentChange: change,
      monthBars: bars,
      monthLetters: letters,
      todayMiles: milesOf(todays),
      todayTrips: todays.length,
      todaySegments: segments,
      streakCells: cells,
      daysDrivenThisMonth: daysDriven,
      milesThisMonth: milesOf(monthTrips),
      checklist: checklist,
      timeline: timeline,
      timelineNext: next,
      timelineInterval: interval,
      costPerMile: cpm,
      costDetail: cpmDetail,
      bigMilesLeft: big?.item?.milesLeft,
      bigTarget: big?.item?.dueMileage,
      bigProgress: big?.item?.progress,
      bigNote: big?.service,
      parkedAt: parked?.parkedAt,
      parkedAgo: ago,
      mapPath: parked == null ? null : mapPath,
    );
  }
}

/// Miles left on a reminder, the trip estimate first (DESIGN.md, Phase 7
/// build design). Null for a date reminder or one never logged.
int? milesLeftOf(ReminderSummary? r) {
  final i = r?.item;
  if (i == null || i.notLogged || !i.milesComeFirst) return null;
  final firm = i.milesLeft;
  // Overdue only from the typed mileage, never from an estimate.
  if (firm != null && firm <= 0) return firm;
  return i.estimatedMilesLeft ?? firm;
}

/// A reminder's due point in a few words for a widget. An estimate from
/// trips is marked with "~".
String shortDueValue(ReminderSummary r, {DateTime? now}) {
  final i = r.item;
  if (i == null || i.notLogged) return r.valueText;
  if (i.milesComeFirst) {
    final firm = i.milesLeft ?? 0;
    if (firm < 0) return '${formatMiles(-firm)} over';
    if (firm == 0) return 'Due now';
    final est = i.estimatedMilesLeft;
    if (est != null) return est <= 0 ? 'Probably due now' : '~${formatMiles(est)}';
    return formatMiles(firm);
  }
  final d = i.dueDate;
  return d == null ? r.valueText : formatDate(d, now: now);
}
