import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/reminder_row.dart';
import '../garage/garage_models.dart';
import 'reminder_sheets.dart';

/// The Reminders tab: every car's reminders and schedule, grouped by car, most
/// urgent first within each car.
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).garage;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final data = store.data;
        if (data == null) return const SizedBox.expand();
        final cars = data.vehicles;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screenSide,
                AppSpace.homeTop,
                AppSpace.screenSide,
                24,
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text('Reminders', style: AppText.screenTitle),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          cars.isEmpty
                              ? 'Add a car on the Garage tab first.'
                              : 'Tap a service to change how often it is due.',
                          style: AppText.body,
                        ),
                      ],
                    ),
                  ),
                  SliverList.builder(
                    itemCount: cars.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: VehicleRemindersSection(
                        vehicle: cars[i],
                        showName: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One car's reminders: the user's own reminders and the schedule, with Add
/// reminder and Add a service. Used on the Reminders tab and on the car's
/// detail screen.
class VehicleRemindersSection extends StatelessWidget {
  const VehicleRemindersSection({
    super.key,
    required this.vehicle,
    this.showName = false,
  });

  final VehicleSummary vehicle;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final rows = vehicle.reminders;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: showName
                  ? Semantics(
                      header: true,
                      child: Text(vehicle.name, style: AppText.sectionTitle),
                    )
                  : const SizedBox.shrink(),
            ),
            SoftButton(
              label: 'Add reminder',
              onTap: () => showAddReminderSheet(context, vehicle),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('Nothing on the schedule.', style: AppText.body),
          )
        else
          ReminderListCard(
            rows: [
              for (var i = 0; i < rows.length; i++)
                ReminderRow(
                  service: rows[i].service,
                  vehicleName: rows[i].detailText,
                  valueText: rows[i].valueText,
                  isWarning: rows[i].isWarning,
                  showDivider: i < rows.length - 1,
                  onTap: () => openReminderSheet(context, vehicle, rows[i]),
                ),
            ],
          ),
        PressFeedback(
          onTap: () => showAddScheduleServiceSheet(context, vehicle),
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSpace.minTap),
            alignment: Alignment.centerLeft,
            child: Text('Add a service to the schedule', style: AppText.link),
          ),
        ),
      ],
    );
  }
}
