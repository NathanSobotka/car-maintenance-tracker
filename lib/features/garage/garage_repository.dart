import '../../data/database.dart';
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

/// Reads the database and builds what the garage screens show.
class GarageRepository {
  GarageRepository(this._db);

  final AppDatabase _db;

  // The catalog never changes while the app runs, so names are read once.
  Map<int, String>? _makes;
  Map<int, String>? _models;
  Map<int, String>? _trims;

  /// Emits the full garage now, and again after every change to a car, a
  /// service record or a reminder.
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
    final readings = await _db.latestReadings();
    final allReminders = await (_db.select(_db.reminders)
          ..where((t) => t.completed.equals(false)))
        .get();

    final owned = <_Built>[];
    final sold = <_Built>[];
    for (final v in allVehicles) {
      final built = _build(
        v,
        allRecords.where((r) => r.vehicleId == v.id).toList(),
        allReminders.where((r) => r.vehicleId == v.id).toList(),
        allPhotos,
        readings[v.id],
        today,
      );
      (v.soldDate == null ? owned : sold).add(built);
    }

    // Most urgent first, then by name so the order does not jump around.
    owned.sort((a, b) {
      final byStatus = b.urgency.index.compareTo(a.urgency.index);
      return byStatus != 0 ? byStatus : a.summary.name.compareTo(b.summary.name);
    });
    sold.sort(
      (a, b) => b.summary.row.soldDate!.compareTo(a.summary.row.soldDate!),
    );

    final comingUp = <_Due>[for (final b in owned) ...b.due]
      ..sort((a, b) {
        final byStatus = b.urgency.index.compareTo(a.urgency.index);
        return byStatus != 0 ? byStatus : a.sortKey.compareTo(b.sortKey);
      });

    return GarageData(
      vehicles: [for (final b in owned) b.summary],
      sold: [for (final b in sold) b.summary],
      comingUp: [for (final d in comingUp) d.summary],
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

  _Built _build(
    Vehicle v,
    List<ServiceRecord> records,
    List<Reminder> reminders,
    List<ReceiptPhoto> allPhotos,
    MileageReading? lastReading,
    DateTime today,
  ) {
    final name = v.nickname.trim().isNotEmpty
        ? v.nickname.trim()
        : vehicleTitle(
            year: v.year,
            make: makeName(v),
            model: modelName(v),
            trim: trimName(v),
          );

    final due = [
      for (final r in reminders) _dueFor(r, v, modelName(v) ?? name, today),
    ]..sort((a, b) {
        final byStatus = b.urgency.index.compareTo(a.urgency.index);
        return byStatus != 0 ? byStatus : a.sortKey.compareTo(b.sortKey);
      });

    final worst = due.isEmpty ? null : due.first;
    final status = switch (worst?.urgency) {
      _Urgency.overdue => VehicleStatus.overdue,
      _Urgency.dueSoon => VehicleStatus.dueSoon,
      _ => VehicleStatus.allCaughtUp,
    };

    final sortedRecords = [...records]
      ..sort((a, b) => b.serviceDate.compareTo(a.serviceDate));
    final yearSpend = records
        .where((r) => r.serviceDate.year == today.year)
        .fold<double>(0, (sum, r) => sum + (r.cost ?? 0));

    final summary = VehicleSummary(
      row: v,
      name: name,
      // Manual mileage is the typed number and the day it was typed, not
      // an estimate (DESIGN.md, Manual mileage mode).
      mileageText: lastReading != null && v.trackingMode == 'manual'
          ? '${formatMiles(v.currentMileage)}, updated ${formatDate(lastReading.readAt, now: today)}'
          : formatMiles(v.currentMileage),
      status: status,
      statusText: worst != null && worst.urgency != _Urgency.ok
          ? worst.statusText
          : 'All caught up',
      progress: worst?.progress,
      progressCaption: worst?.progressCaption,
      stats: VehicleStats(
        milesText: formatNumber(v.currentMileage),
        spentThisYearText: formatMoney(yearSpend),
        servicesText: '${records.length}',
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
              for (final p in allPhotos)
                if (p.serviceRecordId == r.id)
                  ReceiptImage(id: p.id, path: p.filePath),
            ],
            title: r.type,
            subtitle:
                '${formatDate(r.serviceDate, now: today)}, ${formatMiles(r.mileage)}',
            costText: r.cost == null ? '' : formatMoney(r.cost!),
          ),
      ],
      reminders: [for (final d in due) d.summary],
    );
    return _Built(summary, worst?.urgency ?? _Urgency.ok, due);
  }

  /// A first, simple reading of "how close is this reminder". Phase 4 replaces
  /// the thresholds with the editable intervals and the estimated due dates.
  _Due _dueFor(Reminder r, Vehicle v, String vehicleName, DateTime today) {
    final milesLeft =
        r.dueMileage == null ? null : r.dueMileage! - v.currentMileage;
    final daysLeft = r.dueDate == null
        ? null
        : DateTime(r.dueDate!.year, r.dueDate!.month, r.dueDate!.day)
            .difference(DateTime(today.year, today.month, today.day))
            .inDays;

    final overdue = (milesLeft != null && milesLeft <= 0) ||
        (daysLeft != null && daysLeft < 0);
    final soon = (milesLeft != null && milesLeft <= _soonMiles) ||
        (daysLeft != null && daysLeft <= _soonDays);
    final urgency = overdue
        ? _Urgency.overdue
        : soon
            ? _Urgency.dueSoon
            : _Urgency.ok;

    // Show the measure that is closest to running out.
    final useMiles = milesLeft != null &&
        (daysLeft == null || milesLeft / _soonMiles <= daysLeft / _soonDays);
    final String valueText;
    final String statusText;
    if (useMiles) {
      valueText = formatMiles(milesLeft.abs());
      statusText = milesLeft <= 0
          ? '${r.serviceType} overdue by ${formatMiles(-milesLeft)}'
          : '${r.serviceType} due in ${formatMiles(milesLeft)}';
    } else {
      valueText = formatDate(r.dueDate!, now: today);
      statusText = daysLeft! < 0
          ? '${r.serviceType} overdue since ${formatDate(r.dueDate!, now: today)}'
          : '${r.serviceType} due ${formatDate(r.dueDate!, now: today)}';
    }

    double? progress;
    String? caption;
    if (useMiles && r.repeatMiles != null && r.repeatMiles! > 0) {
      progress = ((r.repeatMiles! - milesLeft) / r.repeatMiles!).clamp(0.0, 1.0);
      caption = 'Due at ${formatMiles(r.dueMileage!)}';
    }

    return _Due(
      urgency: urgency,
      statusText: statusText,
      sortKey: useMiles ? milesLeft / _soonMiles : daysLeft! / _soonDays,
      progress: progress,
      progressCaption: caption,
      summary: ReminderSummary(
        service: r.serviceType,
        vehicleName: vehicleName,
        valueText: valueText,
        isWarning: urgency != _Urgency.ok,
      ),
    );
  }

  static const int _soonMiles = 1000;
  static const int _soonDays = 30;
}

/// Ordered so a bigger index is more urgent.
enum _Urgency { ok, dueSoon, overdue }

class _Due {
  const _Due({
    required this.urgency,
    required this.statusText,
    required this.sortKey,
    required this.summary,
    this.progress,
    this.progressCaption,
  });

  final _Urgency urgency;
  final String statusText;

  /// Smaller is more urgent within the same urgency.
  final double sortKey;
  final double? progress;
  final String? progressCaption;
  final ReminderSummary summary;
}

class _Built {
  const _Built(this.summary, this.urgency, this.due);

  final VehicleSummary summary;
  final _Urgency urgency;
  final List<_Due> due;
}
