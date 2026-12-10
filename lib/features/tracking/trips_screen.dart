import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../logic/trip_math.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/swipe_away.dart';
import '../garage/formatters.dart';
import '../garage/garage_models.dart';

final DateFormat _time = DateFormat('h:mm a', 'en_US');

/// Recent trips for one car, each swipeable to delete (a passenger's phone,
/// or a drive in someone else's car).
class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key, required this.vehicleId});

  final int vehicleId;

  static Route<void> route(int vehicleId) => MaterialPageRoute<void>(
    builder: (_) => TripsScreen(vehicleId: vehicleId),
  );

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ColoredBox(
      color: AppColors.background,
      child: ListenableBuilder(
        listenable: scope.garage,
        builder: (context, _) {
          final v = scope.garage.data?.vehicleById(vehicleId);
          if (v == null) return const SizedBox.shrink();
          final cal = v.row.gpsCalibration;
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screenSide,
                  AppSpace.detailTop,
                  AppSpace.screenSide,
                  32,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PressFeedback(
                            onTap: () => Navigator.of(context).maybePop(),
                            child: Container(
                              constraints: const BoxConstraints(
                                minHeight: AppSpace.minTap,
                              ),
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Back to ${v.shortName}',
                                style: AppText.link,
                              ),
                            ),
                          ),
                          Semantics(
                            header: true,
                            child: Text('Trips', style: AppText.detailTitle),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${calibrationText(cal, learned: v.row.gpsCalibrationLearnedAt != null)}. '
                            'Swipe a trip away to delete it.',
                            style: AppText.body,
                          ),
                          const SizedBox(height: 14),
                          if (v.trips.isEmpty)
                            Text(
                              v.row.trackingMode == 'bluetooth'
                                  ? 'No trips yet. They appear after a drive with ${v.row.bluetoothName ?? 'the car’s Bluetooth'}.'
                                  : 'No trips. Turn on Bluetooth tracking in Mileage tracking.',
                              style: AppText.body,
                            ),
                        ],
                      ),
                    ),
                    SliverList.separated(
                      itemCount: v.trips.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) =>
                          _TripCard(vehicle: v, trip: v.trips[i]),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.vehicle, required this.trip});

  final VehicleSummary vehicle;
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final db = AppScope.of(context).db;
    final miles = trip.rawMiles * vehicle.row.gpsCalibration;
    final minutes = trip.endedAt.difference(trip.startedAt).inMinutes;
    return Dismissible(
      key: ValueKey('trip-${trip.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
        ),
        child: Text('Delete', style: AppText.chip(AppColors.dangerText)),
      ),
      onDismissed: (_) async {
        final messenger = ScaffoldMessenger.of(context);
        final copy = trip;
        await db.deleteTrip(trip.id);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              // Swipe sideways to dismiss, as well as the default swipe down.
              dismissDirection: DismissDirection.horizontal,
              content: const SwipeAway(child: Text('Trip deleted.')),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => db.importTracking(
                  newTrips: [copy.toCompanion(true)],
                  newParking: const [],
                ),
              ),
            ),
          );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${formatDate(trip.startedAt)}, ${_time.format(trip.startedAt)}',
                    style: AppText.rowTitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    trip.isTest
                        ? 'Test trip, not counted. $minutes min'
                        : '$minutes min',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            Text('${miles.toStringAsFixed(1)} mi', style: AppText.rowValue),
          ],
        ),
      ),
    );
  }
}
