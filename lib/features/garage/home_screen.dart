import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/reminder_row.dart';
import '../../ui/widgets/section_title.dart';
import '../../ui/widgets/vehicle_cards.dart';
import 'add_service_screen.dart';
import 'add_vehicle_screen.dart';
import 'garage_models.dart';
import 'sold_cars_screen.dart';
import 'update_mileage_sheet.dart';
import 'vehicle_detail_screen.dart';

/// Home (Garage). Built to docs/mockups/a_home.html.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Rows in Coming up.
  static const int comingUpLimit = 5;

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
        // Blank for the first moment while the database is read.
        if (data == null) return const SizedBox.expand();
        return _body(context, data);
      },
    );
  }

  Widget _body(BuildContext context, GarageData data) {
    final vehicles = data.vehicles;
    // Home shows the few most urgent. The Reminders tab has the rest.
    final reminders = data.comingUp.take(comingUpLimit).toList();
    final hero = vehicles.isEmpty ? null : vehicles.first;
    final others = vehicles.skip(1).toList();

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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Semantics(
                          header: true,
                          child: Text('Garage', style: AppText.screenTitle),
                        ),
                        SoftButton(
                          label: 'Add car',
                          onTap: () => _addCar(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      vehicles.isEmpty
                          ? 'No vehicles yet'
                          : '${vehicles.length} ${vehicles.length == 1 ? 'vehicle' : 'vehicles'}, '
                              '${data.comingUp.length} ${data.comingUp.length == 1 ? 'reminder' : 'reminders'}',
                      style: AppText.body,
                    ),
                    const SizedBox(height: 18),
                    if (hero == null)
                      _EmptyGarage(onAdd: () => _addCar(context))
                    else
                      VehicleHeroCard(
                        name: hero.name,
                        mileageText: hero.mileageText,
                        status: hero.status,
                        statusText: hero.statusText,
                        progress: hero.progress,
                        progressCaption: hero.progressCaption,
                        onOpen: () => _open(context, hero),
                        onUpdateMileage: () =>
                            showUpdateMileageSheet(context, hero),
                        onLogService: () => Navigator.of(context)
                            .push(AddServiceScreen.route(hero)),
                      ),
                  ],
                ),
              ),
              SliverList.builder(
                itemCount: others.length,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: VehicleCompactCard(
                    name: others[i].name,
                    mileageText: others[i].mileageText,
                    status: others[i].status,
                    statusText: others[i].statusText,
                    onOpen: () => _open(context, others[i]),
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
            const Icon(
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
