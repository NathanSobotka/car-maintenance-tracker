import '../../data/database.dart';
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
  final List<ReminderSummary> reminders;
}

class VehicleStats {
  const VehicleStats({
    required this.milesText,
    required this.spentThisYearText,
    required this.servicesText,
  });

  final String milesText;
  final String spentThisYearText;
  final String servicesText;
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
  });

  final String service;
  final String vehicleName;

  /// Miles or a date, for example "750 mi" or "Jun 1".
  final String valueText;

  /// Due soon: the dot uses the warning color.
  final bool isWarning;
}

/// Everything the garage screens need, from one read of the database.
class GarageData {
  const GarageData({
    required this.vehicles,
    required this.sold,
    required this.comingUp,
  });

  /// Cars still owned, most urgent first.
  final List<VehicleSummary> vehicles;

  /// Cars no longer owned, newest sale first.
  final List<VehicleSummary> sold;

  /// Active reminders across owned cars, most urgent first.
  final List<ReminderSummary> comingUp;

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
