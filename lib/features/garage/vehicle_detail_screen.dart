import 'package:material_ui/material_ui.dart';

import '../../ui/not_built_yet.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/reminder_row.dart';
import '../../ui/widgets/segmented_tabs.dart';
import '../../ui/widgets/service_record_card.dart';
import '../../ui/widgets/stat_tile.dart';
import 'garage_models.dart';

/// Vehicle detail. Built to docs/mockups/a_vehicle_detail.html (History tab).
class VehicleDetailScreen extends StatefulWidget {
  const VehicleDetailScreen({super.key, required this.vehicle});

  final VehicleSummary vehicle;

  static Route<void> route(VehicleSummary vehicle) => MaterialPageRoute<void>(
        builder: (_) => VehicleDetailScreen(vehicle: vehicle),
      );

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  static const List<String> _tabs = ['History', 'Reminders', 'Details'];
  int _tab = 0;

  /// Room under the list for the floating button: 16 gap + 52 button + 16 gap.
  static const double _bottomRoom = 84;

  @override
  Widget build(BuildContext context) {
    final vehicle = widget.vehicle;
    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screenSide,
                  AppSpace.detailTop,
                  AppSpace.screenSide,
                  0,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(child: _Header(vehicle: vehicle)),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: SegmentedTabs(
                          labels: _tabs,
                          selectedIndex: _tab,
                          onChanged: (i) => setState(() => _tab = i),
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 12)),
                    ..._body(vehicle),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: _bottomRoom),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: AppSpace.screenSide,
            right: AppSpace.screenSide,
            bottom: 16,
            child: PrimaryButton(
              label: 'Add service',
              large: true,
              onTap: () => showNotBuiltYet(context, 'Add service'),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _body(VehicleSummary vehicle) {
    switch (_tab) {
      case 0:
        if (vehicle.records.isEmpty) {
          return const [
            SliverToBoxAdapter(
              child: _Note(
                'No service records yet. Tap Add service to log the first one.',
              ),
            ),
          ];
        }
        return [
          // Lazy, so a 500 record history stays smooth.
          SliverList.separated(
            itemCount: vehicle.records.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final record = vehicle.records[i];
              return ServiceRecordCard(
                title: record.title,
                subtitle: record.subtitle,
                costText: record.costText,
              );
            },
          ),
        ];
      case 1:
        if (vehicle.reminders.isEmpty) {
          return const [
            SliverToBoxAdapter(child: _Note('No reminders for this car.')),
          ];
        }
        return [
          SliverToBoxAdapter(
            child: ReminderListCard(
              rows: [
                for (var i = 0; i < vehicle.reminders.length; i++)
                  ReminderRow(
                    service: vehicle.reminders[i].service,
                    vehicleName: vehicle.reminders[i].vehicleName,
                    valueText: vehicle.reminders[i].valueText,
                    isWarning: vehicle.reminders[i].isWarning,
                    showDivider: i < vehicle.reminders.length - 1,
                  ),
              ],
            ),
          ),
        ];
      default:
        return const [
          SliverToBoxAdapter(
            child: _Note(
              'Tracking mode, specs and the Bluetooth link will show here.',
            ),
          ),
        ];
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PressFeedback(
          onTap: () => Navigator.of(context).maybePop(),
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSpace.minTap),
            alignment: Alignment.centerLeft,
            child: Text('Back to garage', style: AppText.link),
          ),
        ),
        Semantics(
          header: true,
          child: Text(vehicle.name, style: AppText.detailTitle),
        ),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatTile(
                  value: vehicle.stats.milesText,
                  label: 'Miles',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: vehicle.stats.spentThisYearText,
                  label: 'Spent this year',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: vehicle.stats.servicesText,
                  label: 'Services',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A short message for an empty tab.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(text, style: AppText.body),
    );
  }
}
