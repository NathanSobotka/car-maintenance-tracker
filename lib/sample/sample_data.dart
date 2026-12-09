import '../features/garage/garage_models.dart';
import '../ui/theme/app_theme.dart';

/// Sample content copied from the mockups (docs/mockups/a_home.html and
/// a_vehicle_detail.html). It exists only so Phase 1 can be checked against the
/// mockups. Phase 2 replaces it with real data from the database.
abstract final class SampleData {
  static const List<ReminderSummary> civicReminders = [
    ReminderSummary(
      service: 'Oil change',
      vehicleName: 'Civic',
      valueText: '750 mi',
      isWarning: true,
    ),
    ReminderSummary(
      service: 'Tire rotation',
      vehicleName: 'Civic',
      valueText: 'Jun 1',
    ),
  ];

  static const List<ReminderSummary> fordReminders = [
    ReminderSummary(
      service: 'Cabin air filter',
      vehicleName: 'F-150',
      valueText: 'Jul 15',
    ),
  ];

  static const VehicleSummary civic = VehicleSummary(
    id: 1,
    name: '2022 Honda Civic Sport',
    mileageText: '48,250 mi',
    status: VehicleStatus.dueSoon,
    statusText: 'Oil change due in 750 mi',
    progress: 0.85,
    progressCaption: 'Last done at 45,800 mi, due at 51,000 mi',
    stats: VehicleStats(
      milesText: '48,250',
      spentThisYearText: r'$612',
      servicesText: '14',
    ),
    records: [
      ServiceRecordSummary(
        title: 'Oil change',
        subtitle: 'Mar 12, 45,800 mi',
        costText: r'$74',
      ),
      ServiceRecordSummary(
        title: 'Tire rotation',
        subtitle: 'Jan 28, 43,900 mi',
        costText: r'$35',
      ),
      ServiceRecordSummary(
        title: 'Front brake pads',
        subtitle: 'Nov 3, 41,200 mi',
        costText: r'$289',
      ),
      ServiceRecordSummary(
        title: 'Engine air filter',
        subtitle: 'Sep 15, 39,600 mi',
        costText: r'$28',
      ),
    ],
    reminders: civicReminders,
  );

  static const VehicleSummary ford = VehicleSummary(
    id: 2,
    name: '2019 Ford F-150 XLT',
    mileageText: '87,400 mi',
    status: VehicleStatus.allCaughtUp,
    statusText: 'All caught up',
    stats: VehicleStats(
      milesText: '87,400',
      spentThisYearText: r'$0',
      servicesText: '0',
    ),
    records: [],
    reminders: fordReminders,
  );

  /// The most urgent car first, as on the Home screen.
  static const List<VehicleSummary> vehicles = [civic, ford];

  /// "Coming up" across all vehicles, sorted by urgency.
  static const List<ReminderSummary> comingUp = [
    ...civicReminders,
    ...fordReminders,
  ];
}
