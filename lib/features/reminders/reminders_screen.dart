import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/motion_widgets.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/reminder_row.dart';
import '../../ui/widgets/vehicle_cards.dart';
import '../garage/garage_models.dart';
import 'reminder_sheets.dart';

/// The Reminders tab: one card per car, like Home. Tapping a card opens that
/// car's reminders.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final StaggerClock _stagger = StaggerClock();

  /// "3 reminders, 6 not logged yet".
  static String summary(VehicleSummary vehicle) {
    final items = vehicle.due.items;
    final set = items.where((i) => !i.notLogged).length;
    final notLogged = items.length - set;
    final parts = [
      '$set ${set == 1 ? 'reminder' : 'reminders'}',
      if (notLogged > 0) '$notLogged not logged yet',
    ];
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).garage;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final data = store.data;
        if (data == null) return const LoadingSkeleton();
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
                              : 'Pick a car to see and change its reminders.',
                          style: AppText.body,
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                  SliverList.builder(
                    itemCount: cars.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: StaggeredEnter(
                        clock: _stagger,
                        index: i,
                        child: VehicleCompactCard(
                          name: cars[i].name,
                          mileageText: summary(cars[i]),
                          status: cars[i].status,
                          statusText: cars[i].statusText,
                          onOpen: () => Navigator.of(context)
                              .push(VehicleRemindersScreen.route(cars[i].id)),
                        ),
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

/// Every reminder for one car, opened from its card on the Reminders tab.
class VehicleRemindersScreen extends StatelessWidget {
  const VehicleRemindersScreen({super.key, required this.vehicleId});

  final int vehicleId;

  static Route<void> route(int vehicleId) => MaterialPageRoute<void>(
        builder: (_) => VehicleRemindersScreen(vehicleId: vehicleId),
      );

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).garage;
    return ColoredBox(
      color: AppColors.background,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          // Null while loading, or once the car is sold or deleted.
          final vehicle = store.data?.vehicleById(vehicleId);
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screenSide,
              AppSpace.detailTop,
              AppSpace.screenSide,
              24,
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: PressFeedback(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Container(
                    constraints:
                        const BoxConstraints(minHeight: AppSpace.minTap),
                    alignment: Alignment.centerLeft,
                    child: Text('Back to reminders', style: AppText.link),
                  ),
                ),
              ),
              if (vehicle != null && !vehicle.isSold) ...[
                Semantics(
                  header: true,
                  child: Text(vehicle.name, style: AppText.detailTitle),
                ),
                const SizedBox(height: 2),
                Text(vehicle.mileageText, style: AppText.body),
                const SizedBox(height: 16),
                VehicleRemindersSection(vehicle: vehicle),
              ],
            ],
          );
        },
      ),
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
