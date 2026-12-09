import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/motion_widgets.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/info_card.dart';
import '../../ui/widgets/segmented_tabs.dart';
import '../../ui/widgets/service_record_card.dart';
import '../../ui/widgets/stat_tile.dart';
import '../reminders/reminders_screen.dart';
import '../specs/recalls_screen.dart';
import '../specs/specs_section.dart';
import '../photo/car_photo_screen.dart';
import '../tracking/parking_screen.dart';
import '../tracking/tracking_setup_screen.dart';
import '../tracking/trips_screen.dart';
import '../../logic/manual_links.dart';
import '../../logic/trip_math.dart';
import 'add_service_screen.dart';
import 'add_vehicle_screen.dart';
import 'formatters.dart';
import 'garage_models.dart';
import 'service_record_screen.dart';
import 'update_mileage_sheet.dart';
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

  // The history cards fade in on the first load only.
  final StaggerClock _stagger = StaggerClock();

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
          return ColoredBox(
            color: AppColors.background,
            child: LoadingSkeleton(),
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
                        onUpdateMileage: () =>
                            showUpdateMileageSheet(context, vehicle),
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
              onTap: () =>
                  Navigator.of(context).push(AddServiceScreen.route(vehicle)),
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
              return StaggeredEnter(
                clock: _stagger,
                index: i,
                child: ServiceRecordCard(
                  title: record.title,
                  subtitle: record.subtitle,
                  costText: record.costText,
                  onTap: () => Navigator.of(context).push(
                    ServiceRecordScreen.route(vehicle.id, record.id),
                  ),
                ),
              );
            },
          ),
        ];
      case 1:
        return [
          SliverToBoxAdapter(
            child: vehicle.isSold
                ? const _Note('Reminders ended when this car was sold.')
                : VehicleRemindersSection(vehicle: vehicle),
          ),
        ];
      default:
        return [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RecallsRow(vehicle: vehicle),
                const SizedBox(height: 16),
                _ManualRow(vehicle: vehicle),
                const SizedBox(height: 16),
                if (!vehicle.isSold) ...[
                  _PhotoRow(vehicle: vehicle),
                  const SizedBox(height: 16),
                ],
                if (!vehicle.isSold) ...[
                  _TrackingCard(vehicle: vehicle),
                  const SizedBox(height: 16),
                ],
                _DetailsCard(vehicle: vehicle),
                SpecsSection(vehicle: vehicle),
              ],
            ),
          ),
        ];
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
  const _Header({
    required this.vehicle,
    required this.onMenu,
    required this.onUpdateMileage,
  });

  final VehicleSummary vehicle;
  final VoidCallback onMenu;
  final VoidCallback onUpdateMileage;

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
                child: SizedBox(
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
                // Tapping Miles opens the Update mileage sheet.
                child: PressFeedback(
                  onTap: onUpdateMileage,
                  child: StatTile(
                    value: vehicle.stats.milesText,
                    label: vehicle.stats.milesEstimated ? 'Miles est.' : 'Miles',
                    countTo: vehicle.stats.miles,
                    format: (n) => formatNumber(n.round()),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: vehicle.stats.spentThisYearText,
                  label: 'Spent this year',
                  countTo: vehicle.stats.spent,
                  format: (n) => formatMoney(n.toDouble()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: vehicle.stats.servicesText,
                  label: 'Services',
                  countTo: vehicle.stats.services,
                  format: (n) => '${n.round()}',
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

/// One tappable row on the Details tab: how many recalls are open. Opens the
/// recall list, where they can be checked again.
class _RecallsRow extends StatelessWidget {
  const _RecallsRow({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  Widget build(BuildContext context) {
    final open = vehicle.openRecalls.length;
    final checked = vehicle.recallsCheckedAt;
    final text = open > 0
        ? (open == 1 ? '1 open recall' : '$open open recalls')
        : checked == null
            ? 'Not checked yet'
            : 'No open recalls';
    return PressFeedback(
      onTap: () => Navigator.of(context).push(RecallsScreen.route(vehicle.id)),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: AppSpace.minTap),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: open > 0 ? AppColors.dangerBg : AppColors.surface,
          border: Border.all(color: AppColors.border, width: AppSpace.borderWidth),
          borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Recalls', style: AppText.caption),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    style: AppText.rowValue.copyWith(
                      color: open > 0 ? AppColors.dangerText : null,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Mileage tracking, GPS correction, trips and the parking spot, on the
/// Details tab (DESIGN.md, Phase 7 build design).
class _TrackingCard extends StatelessWidget {
  const _TrackingCard({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final v = vehicle.row;
    final bluetooth = v.trackingMode == 'bluetooth';
    final navigator = Navigator.of(context);
    return ValueListenableBuilder(
      valueListenable: scope.activeTrip,
      builder: (context, active, _) {
        final driving = active != null && !active.isTest && active.vehicleId == vehicle.id;
        final parked = vehicle.lastParked;
        final rows = <Widget>[
          _LinkRow(
            label: 'Mileage tracking',
            value: bluetooth
                ? 'Bluetooth, ${v.bluetoothName ?? 'no device picked'}'
                : 'Manual, you type the mileage',
            onTap: () => navigator.push(TrackingSetupScreen.route(vehicle.id)),
          ),
          if (bluetooth || vehicle.trips.isNotEmpty) ...[
            _LinkRow(
              label: 'GPS correction',
              value: calibrationText(v.gpsCalibration, learned: v.gpsCalibrationLearnedAt != null),
            ),
            _LinkRow(
              label: 'Trips',
              value: vehicle.trips.isEmpty
                  ? 'None yet'
                  : '${vehicle.trips.length} recorded',
              onTap: () => navigator.push(TripsScreen.route(vehicle.id)),
            ),
            _LinkRow(
              label: 'Parked',
              value: driving
                  ? 'Driving now'
                  : parked == null
                      ? 'No spot saved yet'
                      : 'Parked ${agoText(parked.parkedAt)}',
              onTap: () => navigator.push(ParkingScreen.route(vehicle.id)),
            ),
          ],
        ];
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border, width: AppSpace.borderWidth),
            borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : Border(top: BorderSide(color: AppColors.border, width: AppSpace.borderWidth)),
                  ),
                  child: rows[i],
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Add, replace or remove the car's own photo.
class _PhotoRow extends StatelessWidget {
  const _PhotoRow({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  Widget build(BuildContext context) {
    final r = vehicle.row;
    final value = r.photoWidgetPath == null
        ? 'None yet, tap to add'
        : r.photoCutoutPath != null
            ? 'Background removed'
            : 'Whole photo';
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: AppSpace.borderWidth),
        borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
      ),
      child: _LinkRow(
        label: 'Car photo',
        value: value,
        onTap: () => Navigator.of(context).push(CarPhotoScreen.route(vehicle.id)),
      ),
    );
  }
}

/// Opens the maker's owner's manual page, or a web search for this exact car.
class _ManualRow extends StatelessWidget {
  const _ManualRow({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  Widget build(BuildContext context) {
    final link = manualLinkFor(year: vehicle.row.year, make: vehicle.make, model: vehicle.model);
    final lookups = AppScope.of(context).lookups;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: AppSpace.borderWidth),
        borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
      ),
      child: _LinkRow(
        label: "Owner's manual",
        value: 'Opens ${link.label.replaceFirst('A web', 'a web')}',
        icon: Icons.open_in_new,
        onTap: () => lookups.openUrl(link.url),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.value, this.onTap, this.icon = Icons.chevron_right});

  final String label;
  final String value;
  final VoidCallback? onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: AppSpace.minTap),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.caption),
                const SizedBox(height: 2),
                Text(value, style: AppText.rowValue),
              ],
            ),
          ),
          if (onTap != null) Icon(icon, color: AppColors.textMuted),
        ],
      ),
    );
    return onTap == null ? row : PressFeedback(onTap: onTap, child: row);
  }
}

/// The Details tab. Each value says where it came from. The specs below it
/// come from the VIN, the EPA or the user, and say which.
class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  Widget build(BuildContext context) {
    final v = vehicle.row;
    return InfoCard(
      rows: [
        InfoRow('Year', '${v.year}', source: 'Entered by you'),
        InfoRow('Drivetrain', v.drivetrain, source: 'Entered by you'),
        InfoRow('Paint color', v.paintColor, source: 'Entered by you'),
        InfoRow('VIN', v.vin, source: 'Entered by you'),
      ],
    );
  }
}
