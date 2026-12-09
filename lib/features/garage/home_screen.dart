import 'package:material_ui/material_ui.dart';

import '../../sample/sample_data.dart';
import '../../ui/not_built_yet.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/reminder_row.dart';
import '../../ui/widgets/section_title.dart';
import '../../ui/widgets/vehicle_cards.dart';
import 'garage_models.dart';
import 'vehicle_detail_screen.dart';

/// Home (Garage). Built to docs/mockups/a_home.html.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, VehicleSummary vehicle) {
    Navigator.of(context).push(VehicleDetailScreen.route(vehicle));
  }

  @override
  Widget build(BuildContext context) {
    // Phase 1 uses sample data. The first car is the one with the most urgent
    // reminder.
    const vehicles = SampleData.vehicles;
    const reminders = SampleData.comingUp;
    final hero = vehicles.first;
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
                          onTap: () => showNotBuiltYet(context, 'Add car'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${vehicles.length} vehicles, ${reminders.length} reminders',
                      style: AppText.body,
                    ),
                    const SizedBox(height: 18),
                    VehicleHeroCard(
                      name: hero.name,
                      mileageText: hero.mileageText,
                      status: hero.status,
                      statusText: hero.statusText,
                      progress: hero.progress,
                      progressCaption: hero.progressCaption,
                      onOpen: () => _open(context, hero),
                      onUpdateMileage: () =>
                          showNotBuiltYet(context, 'Update mileage'),
                      onLogService: () =>
                          showNotBuiltYet(context, 'Log service'),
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
            ],
          ),
        ),
      ],
    );
  }
}
