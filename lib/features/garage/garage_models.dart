import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../../data/database.dart';
import '../../logic/reminder_engine.dart';
import '../../ui/theme/app_theme.dart';

/// What the Home and Vehicle detail screens show for one car. Built from the
/// database by `GarageRepository`.
class VehicleSummary {
  const VehicleSummary({
    required this.row,
    required this.name,
    required this.mileageText,
    required this.status,
    required this.statusText,
    this.progress,
    this.progressCaption,
    required this.stats,
    required this.records,
    required this.reminders,
    required this.shortName,
    required this.due,
    required this.intervals,
    this.make,
    this.model,
    this.specs = const [],
    this.recalls = const [],
    this.recallsCheckedAt,
    this.estimatedMileage,
    this.trips = const [],
    this.parking = const [],
  });

  /// The saved car, for the edit form and the Details tab.
  final Vehicle row;

  int get id => row.id;
  bool get isSold => row.soldDate != null;

  final String name;
  final String mileageText;
  final VehicleStatus status;
  final String statusText;

  /// 0 to 1. Null hides the bar (the reminder has no repeat interval).
  final double? progress;
  final String? progressCaption;

  final VehicleStats stats;
  final List<ServiceRecordSummary> records;
  /// Every due item on this car, most urgent first, including services on
  /// the schedule that were never logged.
  final List<ReminderSummary> reminders;

  /// The model name ("Civic"), for reminder rows and notifications.
  final String shortName;

  /// The engine's view of this car: due items, daily average, newest reading.
  final VehicleDue due;

  /// The car's maintenance schedule, for the edit sheet.
  final List<MaintenanceInterval> intervals;

  /// The make and model names as the catalog or the user wrote them, for
  /// the recall and fuel economy lookups.
  final String? make;
  final String? model;

  /// Specs saved for this car, each with where it came from.
  final List<VehicleSpec> specs;

  /// Every recall found for this car, whatever its status.
  final List<Recall> recalls;

  /// When the recall list was last fetched. Null: never checked.
  final DateTime? recallsCheckedAt;

  /// The trip estimate, when trips since the newest typed reading put it
  /// above the typed number. Null in manual mode or without trips.
  final int? estimatedMileage;

  /// Every recorded trip, newest first (test trips included, marked).
  final List<Trip> trips;

  /// Parking spots, newest first (at most 10).
  final List<ParkedLocation> parking;

  ParkedLocation? get lastParked => parking.isEmpty ? null : parking.first;

  /// Recalls still open: not marked fixed or dismissed.
  List<Recall> get openRecalls => [
        for (final r in recalls)
          if (r.status == 'new' || r.status == 'seen') r,
      ];

  VehicleSummary withReminders(List<ReminderSummary> value) => VehicleSummary(
        row: row,
        name: name,
        mileageText: mileageText,
        status: status,
        statusText: statusText,
        progress: progress,
        progressCaption: progressCaption,
        stats: stats,
        records: records,
        reminders: value,
        shortName: shortName,
        due: due,
        intervals: intervals,
        make: make,
        model: model,
        specs: specs,
        recalls: recalls,
        recallsCheckedAt: recallsCheckedAt,
        estimatedMileage: estimatedMileage,
        trips: trips,
        parking: parking,
      );
}

class VehicleStats {
  const VehicleStats({
    required this.milesText,
    required this.spentThisYearText,
    required this.servicesText,
    required this.miles,
    required this.spent,
    required this.services,
    this.milesEstimated = false,
  });

  final String milesText;
  final String spentThisYearText;
  final String servicesText;

  /// The miles come from trips, not a typed reading: the tile says "est.".
  final bool milesEstimated;

  /// The same numbers, for the count up animation.
  final int miles;
  final double spent;
  final int services;
}

class ServiceRecordSummary {
  const ServiceRecordSummary({
    required this.id,
    required this.vehicleId,
    required this.title,
    required this.subtitle,
    required this.costText,
    required this.date,
    required this.mileage,
    this.cost,
    this.notes,
    this.photos = const [],
  });

  final int id;
  final int vehicleId;
  final DateTime date;
  final int mileage;
  final double? cost;
  final String? notes;
  final List<ReceiptImage> photos;

  final String title;

  /// Date, then mileage, for example "Mar 12, 45,800 mi".
  final String subtitle;
  final String costText;
}

/// One saved receipt photo of a service record.
class ReceiptImage {
  const ReceiptImage({required this.id, required this.path});

  final int id;
  final String path;
}

class ReminderSummary {
  const ReminderSummary({
    required this.service,
    required this.vehicleName,
    required this.valueText,
    this.isWarning = false,
    this.detailText = '',
    this.item,
    this.vehicleId,
  });

  final String service;
  final String vehicleName;

  /// Miles or a date, for example "750 mi" or "Jun 1".
  final String valueText;

  /// Due soon or overdue: the dot uses the warning color.
  final bool isWarning;

  /// The interval, last done and estimate notes, for the Reminders tabs.
  final String detailText;

  /// The engine's item, for the edit sheets.
  final DueItem? item;
  final int? vehicleId;
}

/// Everything the garage screens need, from one read of the database.
class GarageData {
  const GarageData({
    required this.vehicles,
    required this.sold,
    required this.comingUp,
    this.nudgeEnabled = true,
    this.themeMode = ThemeMode.system,
    this.notifyInputs = const [],
    this.documents = const [],
    this.expiries = const [],
  });

  /// Everything in the Glovebox.
  final List<GloveboxItem> documents;

  /// Glovebox expiry dates that get a reminder (not for sold cars).
  final List<ExpiryInput> expiries;

  /// Cars still owned, most urgent first.
  final List<VehicleSummary> vehicles;

  /// Cars no longer owned, newest sale first.
  final List<VehicleSummary> sold;

  /// Active reminders across owned cars, most urgent first.
  final List<ReminderSummary> comingUp;

  /// The monthly "Update your mileage?" nudge, from Settings.
  final bool nudgeEnabled;

  /// Light, Dark or Follow phone, from Settings.
  final ThemeMode themeMode;

  /// What the notification plan is built from.
  final List<VehicleNotifyInput> notifyInputs;

  VehicleSummary? vehicleById(int id) {
    for (final v in vehicles) {
      if (v.id == id) return v;
    }
    for (final v in sold) {
      if (v.id == id) return v;
    }
    return null;
  }
}
