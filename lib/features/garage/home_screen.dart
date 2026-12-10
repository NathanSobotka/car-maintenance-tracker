import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../services/tracking.dart';
import '../tracking/parking_screen.dart' show agoText;
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/motion_widgets.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/reminder_row.dart';
import '../../ui/widgets/section_title.dart';
import '../../ui/widgets/vehicle_cards.dart';
import 'add_vehicle_screen.dart';
import 'garage_models.dart';
import 'sold_cars_screen.dart';
import 'vehicle_detail_screen.dart';

/// Home (Garage). Built to docs/mockups/a_home.html.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  /// Rows in Coming up.
  static const int comingUpLimit = 5;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Cards fade in on the first load only.
  final StaggerClock _stagger = StaggerClock();

  /// "Driving now" or "Parked 2 h ago", only for cars tracked over Bluetooth.
  String? _whereText(VehicleSummary v, ActiveTrip? active) {
    if (v.row.trackingMode != 'bluetooth') return null;
    if (active != null && !active.isTest && active.vehicleId == v.id) return 'Driving now';
    final parked = v.lastParked;
    return parked == null ? null : 'Parked ${agoText(parked.parkedAt)}';
  }

  void _open(BuildContext context, VehicleSummary vehicle) {
    Navigator.of(context).push(VehicleDetailScreen.route(vehicle.id));
  }

  void _addCar(BuildContext context) {
    Navigator.of(context).push(AddVehicleScreen.route());
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).garage;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final data = store.data;
        // Grey blocks if the database takes over 150 ms, blank before that.
        if (data == null) return const LoadingSkeleton();
        return _body(context, data);
      },
    );
  }

  Widget _body(BuildContext context, GarageData data) {
    final vehicles = data.vehicles;
    // Home shows the few most urgent. The Reminders tab has the rest.
    final reminders = data.comingUp.take(HomeScreen.comingUpLimit).toList();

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
                    // The button's top is level with the top of the capital
                    // letters in "Garage", beside both header lines.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text('Garage',
                                      style: AppText.screenTitle),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  vehicles.isEmpty
                                      ? 'No vehicles yet'
                                      : '${vehicles.length} ${vehicles.length == 1 ? 'vehicle' : 'vehicles'}, '
                                          '${data.comingUp.length} ${data.comingUp.length == 1 ? 'reminder' : 'reminders'}',
                                  style: AppText.body,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: SoftButton(
                            label: 'Add car',
                            onTap: () => _addCar(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (vehicles.isEmpty) ...[
                      const SizedBox(height: 12),
                      _EmptyGarage(onAdd: () => _addCar(context)),
                    ],
                  ],
                ),
              ),
              // Every car, most urgent first, in the compact card.
              SliverList.builder(
                itemCount: vehicles.length,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: StaggeredEnter(
                    clock: _stagger,
                    index: i,
                    child: ValueListenableBuilder(
                      valueListenable: AppScope.of(context).activeTrip,
                      builder: (context, active, _) => VehicleCompactCard(
                        name: vehicles[i].name,
                        mileageText: vehicles[i].mileageText,
                        status: vehicles[i].status,
                        statusText: vehicles[i].statusText,
                        openRecalls: vehicles[i].openRecalls.length,
                        whereText: _whereText(vehicles[i], active),
                        onOpen: () => _open(context, vehicles[i]),
                      ),
                    ),
                  ),
                ),
              ),
              if (reminders.isNotEmpty)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionTitle('Coming up'),
                      ReminderListCard(
                        rows: [
                          for (var i = 0; i < reminders.length; i++)
                            ReminderRow(
                              service: reminders[i].service,
                              vehicleName: reminders[i].vehicleName,
                              valueText: reminders[i].valueText,
                              isWarning: reminders[i].isWarning,
                              showDivider: i < reminders.length - 1,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              // Hidden when there are no sold cars.
              if (data.sold.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: _SoldCarsRow(
                      count: data.sold.length,
                      onTap: () => Navigator.of(context)
                          .push(SoldCarsScreen.route()),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Add your first car": shown when the garage is empty.
class _EmptyGarage extends StatelessWidget {
  const _EmptyGarage({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
          color: AppColors.border,
          width: AppSpace.borderWidth,
        ),
        borderRadius: BorderRadius.circular(AppSpace.heroRadius),
      ),
      child: Column(
        children: [
          Text('Add your first car', style: AppText.cardTitle),
          const SizedBox(height: 4),
          Text(
            'Track its service history and get reminders.',
            style: AppText.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          PrimaryButton(label: 'Add car', onTap: onAdd),
        ],
      ),
    );
  }
}

class _SoldCarsRow extends StatelessWidget {
  const _SoldCarsRow({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressFeedback(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpace.minTap),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(
            color: AppColors.border,
            width: AppSpace.borderWidth,
          ),
          borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
        ),
        child: Row(
          children: [
            Expanded(child: Text('Sold cars', style: AppText.rowTitle)),
            Text('$count', style: AppText.body),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right,
              size: 22,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
