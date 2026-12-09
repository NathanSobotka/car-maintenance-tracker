import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../ui/not_built_yet.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/reminder_row.dart';
import '../../ui/widgets/segmented_tabs.dart';
import '../../ui/widgets/service_record_card.dart';
import '../../ui/widgets/stat_tile.dart';
import 'add_vehicle_screen.dart';
import 'formatters.dart';
import 'garage_models.dart';
import 'vehicle_actions.dart';

/// Vehicle detail. Built to docs/mockups/a_vehicle_detail.html (History tab).
class VehicleDetailScreen extends StatefulWidget {
  const VehicleDetailScreen({super.key, required this.vehicleId});

  final int vehicleId;

  static Route<void> route(int vehicleId) => MaterialPageRoute<void>(
        builder: (_) => VehicleDetailScreen(vehicleId: vehicleId),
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
    final store = AppScope.of(context).garage;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final vehicle = store.data?.vehicleById(widget.vehicleId);
        // Null while loading, and right after the car is deleted.
        if (vehicle == null) {
          return const ColoredBox(
            color: AppColors.background,
            child: SizedBox.expand(),
          );
        }
        return _content(context, vehicle);
      },
    );
  }

  Widget _content(BuildContext context, VehicleSummary vehicle) {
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
                    SliverToBoxAdapter(
                      child: _Header(
                        vehicle: vehicle,
                        onMenu: () => _openMenu(context, vehicle),
                      ),
                    ),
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
        return [SliverToBoxAdapter(child: _DetailsCard(vehicle: vehicle))];
    }
  }

  Future<void> _openMenu(BuildContext context, VehicleSummary vehicle) async {
    final navigator = Navigator.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpace.heroRadius),
        ),
      ),
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MenuRow(
              label: 'Edit car',
              onTap: () => Navigator.of(sheet).pop('edit'),
            ),
            if (vehicle.isSold)
              MenuRow(
                label: 'Restore to garage',
                onTap: () => Navigator.of(sheet).pop('restore'),
              )
            else
              MenuRow(
                label: 'Sold or no longer own',
                onTap: () => Navigator.of(sheet).pop('sold'),
              ),
            MenuRow(
              label: 'Delete permanently',
              destructive: true,
              onTap: () => Navigator.of(sheet).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    switch (choice) {
      case 'edit':
        await navigator.push(AddVehicleScreen.route(vehicle: vehicle.row));
      case 'sold':
        if (await showSoldSheet(context, vehicle)) navigator.pop();
      case 'restore':
        await AppScope.of(context).db.restoreVehicle(vehicle.id);
      case 'delete':
        if (await confirmDeleteVehicle(context, vehicle)) navigator.pop();
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.vehicle, required this.onMenu});

  final VehicleSummary vehicle;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: PressFeedback(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Container(
                    constraints:
                        const BoxConstraints(minHeight: AppSpace.minTap),
                    alignment: Alignment.centerLeft,
                    child: Text('Back to garage', style: AppText.link),
                  ),
                ),
              ),
            ),
            PressFeedback(
              onTap: onMenu,
              child: Semantics(
                button: true,
                label: 'More options',
                child: const SizedBox(
                  width: AppSpace.minTap,
                  height: AppSpace.minTap,
                  child: Icon(Icons.more_vert, color: AppColors.text),
                ),
              ),
            ),
          ],
        ),
        Semantics(
          header: true,
          child: Text(vehicle.name, style: AppText.detailTitle),
        ),
        if (vehicle.isSold)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Sold ${formatDate(vehicle.row.soldDate!)}. History is kept.',
              style: AppText.body,
            ),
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

/// The Details tab. Each value says where it came from. Until a real source
/// (the VIN decode, Phase 6) fills a field, it is whatever the user typed.
class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  Widget build(BuildContext context) {
    final v = vehicle.row;
    final rows = <_DetailRow>[
      _DetailRow(
        'Mileage tracking',
        v.trackingMode == 'bluetooth'
            ? 'Bluetooth (estimated)'
            : 'Manual, you type the mileage',
      ),
      _DetailRow('Year', '${v.year}', source: 'Entered by you'),
      _DetailRow('Drivetrain', v.drivetrain, source: 'Entered by you'),
      _DetailRow('Paint color', v.paintColor, source: 'Entered by you'),
      _DetailRow('VIN', v.vin, source: 'Entered by you'),
    ];
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
          color: AppColors.border,
          width: AppSpace.borderWidth,
        ),
        borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : const Border(
                        bottom: BorderSide(
                          color: AppColors.border,
                          width: AppSpace.borderWidth,
                        ),
                      ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rows[i].label, style: AppText.caption),
                  const SizedBox(height: 2),
                  Text(rows[i].value ?? 'Not set', style: AppText.rowValue),
                  if (rows[i].source != null && rows[i].value != null)
                    Text(rows[i].source!, style: AppText.captionSmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailRow {
  const _DetailRow(this.label, this.value, {this.source});

  final String label;
  final String? value;
  final String? source;
}
