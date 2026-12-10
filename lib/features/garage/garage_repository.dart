import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../../data/database.dart';
import '../../logic/reminder_engine.dart';
import '../../logic/trip_math.dart';
import '../../ui/theme/app_theme.dart';
import 'formatters.dart';
import 'garage_models.dart';

/// "2022 Honda Civic Sport": year, make, model and trim, skipping blanks.
String vehicleTitle({
  required int year,
  String? make,
  String? model,
  String? trim,
}) {
  final parts = <String>[
    '$year',
    for (final p in [make, model, trim])
      if (p != null && p.trim().isNotEmpty) p.trim(),
  ];
  return parts.join(' ');
}

/// Settings keys.
abstract final class SettingKeys {
  /// "true" or "false". The monthly "Update your mileage?" nudge. On unless
  /// turned off.
  static const String nudgeEnabled = 'nudge_enabled';

  /// When the recall list for car [vehicleId] was last fetched (ISO 8601).
  static String recallChecked(int vehicleId) => 'recall_checked_$vehicleId';

  /// "light", "dark" or "system" (Follow phone, the default).
  static const String themeMode = 'theme_mode';
}

/// The saved theme choice. Anything unknown means Follow phone.
ThemeMode themeModeFromSetting(String? value) => switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

/// Reads the database and builds what the garage screens show. Every status,
/// due point and estimate comes from `reminder_engine.dart`.
class GarageRepository {
  GarageRepository(this._db);

  final AppDatabase _db;

  // The catalog never changes while the app runs, so names are read once.
  Map<int, String>? _makes;
  Map<int, String>? _models;
  Map<int, String>? _trims;

  /// Emits the full garage now, and again after every change to a car, a
  /// service record, a reading, a reminder, the schedule or a setting.
  Stream<GarageData> watch() async* {
    yield await load();
    await for (final _ in _db.watchGarageChanges()) {
      yield await load();
    }
  }

  Future<GarageData> load({DateTime? now}) async {
    final today = now ?? DateTime.now();
    await _loadCatalogNames();

    final allVehicles = await _db.select(_db.vehicles).get();
    final allRecords = await _db.select(_db.serviceRecords).get();
    final allPhotos = await _db.select(_db.receiptPhotos).get();
    final allReadings = await _db.select(_db.mileageReadings).get();
    final allIntervals = await _db.allIntervals();
    final allReminders = await (_db.select(_db.reminders)
          ..where((t) => t.completed.equals(false)))
        .get();
    final allSpecs = await _db.allSpecs();
    final allTrips = await _db.allTrips();
    final allParking = await _db.allParking();
    final allRecalls = await _db.allRecalls();
    final documents = await _db.allGloveboxItems();
    final nudgeEnabled =
        (await _db.setting(SettingKeys.nudgeEnabled)) != 'false';
    final themeMode =
        themeModeFromSetting(await _db.setting(SettingKeys.themeMode));

    final owned = <VehicleSummary>[];
    final sold = <VehicleSummary>[];
    for (final v in allVehicles) {
      final checked = await _db.setting(SettingKeys.recallChecked(v.id));
      final summary = _build(
        v,
        specs: allSpecs.where((s) => s.vehicleId == v.id).toList(),
        recalls: allRecalls.where((r) => r.vehicleId == v.id).toList(),
        trips: allTrips.where((t) => t.vehicleId == v.id).toList(),
        parking: allParking.where((p) => p.vehicleId == v.id).toList(),
        recallsCheckedAt: checked == null ? null : DateTime.tryParse(checked),
        records: allRecords.where((r) => r.vehicleId == v.id).toList(),
        photos: allPhotos,
        readings: allReadings.where((r) => r.vehicleId == v.id).toList(),
        intervals: allIntervals.where((i) => i.vehicleId == v.id).toList(),
        reminders: allReminders.where((r) => r.vehicleId == v.id).toList(),
        today: today,
      );
      (v.soldDate == null ? owned : sold).add(summary);
    }

    // Hero card choice (DESIGN.md, Status rules): an overdue car first, then
    // the nearest due soon, otherwise the one used most recently.
    owned.sort((a, b) {
      final byUrgency = b.due.urgency.index.compareTo(a.due.urgency.index);
      if (byUrgency != 0) return byUrgency;
      if (a.due.urgency != Urgency.ok) {
        final byKey =
            a.due.mostUrgent!.sortKey.compareTo(b.due.mostUrgent!.sortKey);
        if (byKey != 0) return byKey;
      } else {
        final aAt = a.due.latestReading?.at;
        final bAt = b.due.latestReading?.at;
        if (aAt != null && bAt != null && aAt != bAt) return bAt.compareTo(aAt);
        if (aAt != bAt) return aAt == null ? 1 : -1;
      }
      return a.name.compareTo(b.name);
    });
    sold.sort((a, b) => b.row.soldDate!.compareTo(a.row.soldDate!));

    // Coming up: every logged item on owned cars, most urgent first.
    final all = <(DueItem, VehicleSummary)>[
      for (final v in owned)
        for (final item in v.due.items)
          if (!item.notLogged) (item, v),
    ]..sort((a, b) => compareDue(a.$1, b.$1));

    return GarageData(
      vehicles: owned,
      sold: sold,
      comingUp: [
        for (final (item, v) in all) reminderSummary(item, v, today: today),
      ],
      nudgeEnabled: nudgeEnabled,
      themeMode: themeMode,
      documents: documents,
      expiries: [
        for (final d in documents)
          if (d.expiresOn != null && !sold.any((v) => v.id == d.vehicleId))
            ExpiryInput(
              title: d.title,
              date: d.expiresOn!,
              vehicleId: d.vehicleId,
              carName: owned
                  .where((v) => v.id == d.vehicleId)
                  .map((v) => v.shortName)
                  .firstOrNull,
            ),
      ],
      notifyInputs: [
        for (final v in owned)
          VehicleNotifyInput(
            name: v.shortName,
            due: v.due,
            manualMileage: v.row.trackingMode == 'manual',
          ),
      ],
    );
  }

  Future<void> _loadCatalogNames() async {
    if (_makes != null) return;
    _makes = {for (final m in await _db.select(_db.carMakes).get()) m.id: m.name};
    _models = {
      for (final m in await _db.select(_db.carModels).get()) m.id: m.name,
    };
    _trims = {
      for (final t in await _db.select(_db.carTrims).get()) t.id: t.name,
    };
  }

  /// The make name, from the catalog or typed by the user.
  String? makeName(Vehicle v) {
    final id = v.makeId;
    return id == null ? v.customMake : _makes?[id];
  }

  String? modelName(Vehicle v) {
    final id = v.modelId;
    return id == null ? v.customModel : _models?[id];
  }

  String? trimName(Vehicle v) {
    final id = v.trimId;
    return id == null ? v.customTrim : _trims?[id];
  }

  VehicleSummary _build(
    Vehicle v, {
    required List<ServiceRecord> records,
    required List<ReceiptPhoto> photos,
    required List<MileageReading> readings,
    required List<MaintenanceInterval> intervals,
    required List<Reminder> reminders,
    required List<VehicleSpec> specs,
    required List<Recall> recalls,
    required DateTime? recallsCheckedAt,
    required List<Trip> trips,
    required List<ParkedLocation> parking,
    required DateTime today,
  }) {
    final name = v.nickname.trim().isNotEmpty
        ? v.nickname.trim()
        : vehicleTitle(
            year: v.year,
            make: makeName(v),
            model: modelName(v),
            trim: trimName(v),
          );

    // The trip estimate (DESIGN.md, Phase 7 build design): the newest typed
    // reading plus calibrated trip miles since. Only for a car in Bluetooth
    // mode; switching to manual keeps the trips but stops estimating.
    // A service saved at an old mileage must not move the baseline (see
    // consistentReadings).
    final usable = consistentReadings(
      [for (final r in readings) ReadingPoint(r.mileage, r.readAt)],
      v.currentMileage,
    );
    ReadingPoint? typed;
    for (final r in usable) {
      if (typed == null || r.at.isAfter(typed.at)) typed = r;
    }
    final typedAt = typed?.at ?? v.createdAt;
    final counted = [
      for (final t in trips)
        if (!t.isTest && t.endedAt.isAfter(typedAt)) t,
    ];
    int? estimated;
    DateTime? estimatedAt;
    if (v.trackingMode == 'bluetooth' && counted.isNotEmpty) {
      final miles = estimatedMileage(
        typedMileage: v.currentMileage,
        typedAt: typedAt,
        trips: [
          for (final t in counted)
            TripPoint(startedAt: t.startedAt, endedAt: t.endedAt, rawMiles: t.rawMiles),
        ],
        calibration: v.gpsCalibration,
      ).floor();
      if (miles > v.currentMileage) {
        estimated = miles;
        estimatedAt = counted
            .map((t) => t.endedAt)
            .reduce((a, b) => a.isAfter(b) ? a : b);
      }
    }

    final due = computeVehicleDue(
      VehicleInput(
        id: v.id,
        currentMileage: v.currentMileage,
        estimatedMileage: estimated,
        estimatedAt: estimatedAt,
        readings: usable,
        intervals: [
          for (final i in intervals)
            IntervalInput(
              id: i.id,
              serviceType: i.serviceType,
              intervalMiles: i.intervalMiles,
              intervalMonths: i.intervalMonths,
              enabled: i.enabled,
            ),
        ],
        services: [
          for (final r in records)
            ServiceInput(
              serviceType: r.type,
              date: r.serviceDate,
              mileage: r.mileage,
            ),
        ],
        customReminders: [
          for (final r in reminders)
            CustomReminderInput(
              id: r.id,
              serviceType: r.serviceType,
              dueMileage: r.dueMileage,
              dueDate: r.dueDate,
            ),
        ],
      ),
      now: today,
    );

    final worst = due.mostUrgent;
    final status = switch (due.urgency) {
      Urgency.overdue => VehicleStatus.overdue,
      Urgency.dueSoon => VehicleStatus.dueSoon,
      Urgency.ok => VehicleStatus.allCaughtUp,
    };

    final sortedRecords = [...records]
      ..sort((a, b) => b.serviceDate.compareTo(a.serviceDate));
    final yearSpend = records
        .where((r) => r.serviceDate.year == today.year)
        .fold<double>(0, (sum, r) => sum + (r.cost ?? 0));
    final lastReading = due.latestReading;

    final summary = VehicleSummary(
      make: makeName(v),
      model: modelName(v),
      specs: specs,
      recalls: recalls,
      recallsCheckedAt: recallsCheckedAt,
      row: v,
      name: name,
      shortName: modelName(v) ?? name,
      // Manual mileage is the typed number and the day it was typed, not
      // an estimate (DESIGN.md, Manual mileage mode).
      mileageText: estimated != null
          ? '${formatMiles(estimated)} est.'
          : lastReading != null
              ? '${formatMiles(v.currentMileage)}, updated ${formatDate(lastReading.at, now: today)}'
              : formatMiles(v.currentMileage),
      estimatedMileage: estimated,
      trips: trips,
      parking: parking,
      status: status,
      statusText: worst != null && worst.urgency != Urgency.ok
          ? statusText(worst, today: today)
          : 'All caught up',
      progress: worst?.urgency == Urgency.ok ? null : worst?.progress,
      progressCaption:
          worst?.urgency == Urgency.ok ? null : progressCaption(worst, today: today),
      stats: VehicleStats(
        milesText: formatNumber(estimated ?? v.currentMileage),
        milesEstimated: estimated != null,
        spentThisYearText: formatMoney(yearSpend),
        servicesText: '${records.length}',
        miles: estimated ?? v.currentMileage,
        spent: yearSpend,
        services: records.length,
      ),
      records: [
        for (final r in sortedRecords)
          ServiceRecordSummary(
            id: r.id,
            vehicleId: r.vehicleId,
            date: r.serviceDate,
            mileage: r.mileage,
            cost: r.cost,
            notes: r.notes,
            photos: [
              for (final p in photos)
                if (p.serviceRecordId == r.id)
                  ReceiptImage(id: p.id, path: p.filePath),
            ],
            title: r.type,
            subtitle:
                '${formatDate(r.serviceDate, now: today)}, ${formatMiles(r.mileage)}',
            costText: r.cost == null ? '' : formatMoney(r.cost!),
          ),
      ],
      reminders: const [],
      due: due,
      intervals: intervals,
    );
    return summary.withReminders([
      for (final item in due.items) reminderSummary(item, summary, today: today),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Wording. Estimates always say so ("about", "probably", "estimate").
// ---------------------------------------------------------------------------

String _intervalText(int? miles, int? months) {
  final parts = [
    if (miles != null) formatMiles(miles),
    if (months != null) '$months ${months == 1 ? 'month' : 'months'}',
  ];
  return 'Every ${parts.join(' or ')}';
}

/// The value on the right of a reminder row: "750 mi, about Aug 19", "Jun 1".
String valueText(DueItem item, {required DateTime today}) {
  if (item.notLogged) return 'Not logged';
  if (item.milesComeFirst) {
    final left = item.milesLeft!;
    if (left < 0) return '${formatMiles(-left)} over';
    if (left == 0) return 'Due now';
    final estLeft = item.estimatedMilesLeft;
    final est = item.estimatedDate;
    if (estLeft != null) {
      if (estLeft <= 0) return 'Probably due now';
      return est == null
          ? '~${formatMiles(estLeft)}'
          : '~${formatMiles(estLeft)}, ${formatDate(est, now: today)}';
    }
    return est == null
        ? formatMiles(left)
        : '${formatMiles(left)}, about ${formatDate(est, now: today)}';
  }
  return formatDate(item.dueDate!, now: today);
}

/// The chip text: "Oil change due in 750 mi".
String statusText(DueItem item, {required DateTime today}) {
  final s = item.serviceType;
  if (item.milesComeFirst) {
    final left = item.milesLeft!;
    if (left < 0) return '$s overdue by ${formatMiles(-left)}';
    if (left == 0) return '$s due now';
    final estLeft = item.estimatedMilesLeft;
    if ((estLeft != null && estLeft <= 0) ||
        (item.estimatedDaysLeft ?? 1) < 0) {
      return '$s probably due now';
    }
    if (estLeft != null) return '$s due in about ${formatMiles(estLeft)}';
    return '$s due in ${formatMiles(left)}';
  }
  final date = formatDate(item.dueDate!, now: today);
  return (item.daysLeft ?? 0) < 0 ? '$s overdue since $date' : '$s due $date';
}

/// Under the progress bar: "Last done at 45,800 mi, due at 51,000 mi".
String? progressCaption(DueItem? item, {required DateTime today}) {
  final last = item?.lastDone;
  if (item == null || last == null || item.progress == null) return null;
  if (item.dueMileage != null) {
    return 'Last done at ${formatMiles(last.mileage)}, '
        'due at ${formatMiles(item.dueMileage!)}';
  }
  return 'Last done ${formatDate(last.date, now: today)}, '
      'due ${formatDate(item.dueDate!, now: today)}';
}

/// The line under the service name on the Reminders tabs.
String detailText(DueItem item, {required DateTime today}) {
  final parts = <String>[];
  final interval = item.interval;
  if (interval != null) {
    parts.add(_intervalText(interval.intervalMiles, interval.intervalMonths));
  } else {
    parts.add('Your reminder');
  }
  final last = item.lastDone;
  if (item.notLogged) {
    parts.add('Not logged yet. Log it to get a reminder.');
  } else if (last != null) {
    parts.add('Last done ${formatDate(last.date, now: today)} '
        'at ${formatMiles(last.mileage)}');
  }
  if (item.estimatedDate != null) {
    parts.add(item.estimateStale
        ? 'Estimate may be out of date. Update your mileage.'
        : 'Date estimated from how much you drive');
  }
  return parts.join('. ');
}

ReminderSummary reminderSummary(
  DueItem item,
  VehicleSummary vehicle, {
  required DateTime today,
}) =>
    ReminderSummary(
      service: item.serviceType,
      vehicleName: vehicle.shortName,
      valueText: valueText(item, today: today),
      isWarning: item.urgency != Urgency.ok,
      detailText: detailText(item, today: today),
      item: item,
      vehicleId: vehicle.id,
    );
