import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../logic/trip_math.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../garage/formatters.dart';

final DateFormat _time = DateFormat('h:mm a', 'en_US');

/// "2 h ago", "5 min ago", "3 days ago".
String agoText(DateTime at, {DateTime? now}) {
  final d = (now ?? DateTime.now()).difference(at);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  final days = d.inDays;
  return days == 1 ? '1 day ago' : '$days days ago';
}

/// Where a car was parked (DESIGN.md, Where did I park): a Google map with a
/// pin and an accuracy circle, when the Maps key is set up. Without it, the
/// same facts and an Open in Maps button.
class ParkingScreen extends StatefulWidget {
  const ParkingScreen({super.key, required this.vehicleId});

  final int vehicleId;

  static Route<void> route(int vehicleId) => MaterialPageRoute<void>(
    builder: (_) => ParkingScreen(vehicleId: vehicleId),
  );

  @override
  State<ParkingScreen> createState() => _ParkingScreenState();
}

class _ParkingScreenState extends State<ParkingScreen> {
  bool? _hasKey;
  ({double lat, double lon})? _here;
  int? _selectedId;
  GoogleMapController? _map;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final tracking = AppScope.of(context).tracking;
      bool key = false;
      ({double lat, double lon})? here;
      try {
        key = await tracking.hasMapsKey();
        here = await tracking.lastLocation();
      } catch (e) {
        debugPrint('CarVitals: parking screen lookup failed: $e');
      }
      if (mounted) {
        setState(() {
          _hasKey = key;
          _here = here;
        });
      }
    });
  }

  @override
  void dispose() {
    _map?.dispose();
    super.dispose();
  }

  Future<void> _directions(ParkedLocation p) async {
    final lookups = AppScope.of(context).lookups;
    final nav = Uri.parse(
      'google.navigation:q=${p.latitude},${p.longitude}&mode=w',
    );
    final opened = await lookups.openUrl(nav).catchError((_) => false);
    if (!opened) {
      await lookups.openUrl(
        Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': '${p.latitude},${p.longitude}',
          'travelmode': 'walking',
        }),
      );
    }
  }

  void _select(ParkedLocation p) {
    setState(() => _selectedId = p.id);
    _map?.animateCamera(
      CameraUpdate.newLatLng(LatLng(p.latitude, p.longitude)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ColoredBox(
      color: AppColors.background,
      child: ListenableBuilder(
        listenable: scope.garage,
        builder: (context, _) {
          final v = scope.garage.data?.vehicleById(widget.vehicleId);
          if (v == null) return const SizedBox.shrink();
          final spots = v.parking;
          final spot =
              spots.where((p) => p.id == _selectedId).firstOrNull ??
              v.lastParked;
          final here = _here;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screenSide,
              AppSpace.detailTop,
              AppSpace.screenSide,
              32,
            ),
            children: [
              PressFeedback(
                onTap: () => Navigator.of(context).maybePop(),
                child: Container(
                  constraints: const BoxConstraints(minHeight: AppSpace.minTap),
                  alignment: Alignment.centerLeft,
                  child: Text('Back to ${v.shortName}', style: AppText.link),
                ),
              ),
              Semantics(
                header: true,
                child: Text(
                  'Where it\u2019s parked',
                  style: AppText.detailTitle,
                ),
              ),
              const SizedBox(height: 14),
              if (spot == null)
                Text(
                  'No parking spot yet. It is saved when the phone leaves ${v.row.bluetoothName ?? 'the car\u2019s Bluetooth'}.',
                  style: AppText.body,
                )
              else ...[
                if (_hasKey == true)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      AppSpace.listCardRadius,
                    ),
                    child: SizedBox(
                      height: 320,
                      child: RepaintBoundary(
                        child: GoogleMap(
                          key: const ValueKey('parking-map'),
                          initialCameraPosition: CameraPosition(
                            target: LatLng(spot.latitude, spot.longitude),
                            zoom: 17,
                          ),
                          onMapCreated: (c) => _map = c,
                          myLocationEnabled: here != null,
                          myLocationButtonEnabled: false,
                          mapToolbarEnabled: false,
                          markers: {
                            Marker(
                              markerId: MarkerId('spot-${spot.id}'),
                              position: LatLng(spot.latitude, spot.longitude),
                              infoWindow: InfoWindow(title: v.shortName),
                            ),
                          },
                          circles: {
                            if (spot.accuracyMeters != null)
                              Circle(
                                circleId: CircleId('acc-${spot.id}'),
                                center: LatLng(spot.latitude, spot.longitude),
                                radius: spot.accuracyMeters!,
                                strokeWidth: 1,
                                strokeColor: AppColors.primary,
                                fillColor: AppColors.primary.withValues(
                                  alpha: 0.15,
                                ),
                              ),
                          },
                        ),
                      ),
                    ),
                  ),
                if (_hasKey == true) const SizedBox(height: 14),
                Text(
                  'Parked ${formatDate(spot.parkedAt)}, ${_time.format(spot.parkedAt)} (${agoText(spot.parkedAt)})',
                  style: AppText.rowTitle,
                ),
                const SizedBox(height: 4),
                Text(accuracyText(spot.accuracyMeters), style: AppText.body),
                if (here != null)
                  Text(
                    distanceText(
                      distanceMeters(
                        here.lat,
                        here.lon,
                        spot.latitude,
                        spot.longitude,
                      ),
                    ),
                    style: AppText.body,
                  ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    PrimaryButton(
                      label: 'Directions',
                      onTap: () => _directions(spot),
                    ),
                    if (_hasKey == false)
                      OutlineButton(
                        label: 'Open in Maps',
                        onTap: () => scope.lookups.openUrl(
                          Uri.https('www.google.com', '/maps/search/', {
                            'api': '1',
                            'query': '${spot.latitude},${spot.longitude}',
                          }),
                        ),
                      ),
                  ],
                ),
                if (spots.length > 1) ...[
                  const SizedBox(height: 24),
                  Text('Earlier spots', style: AppText.sectionTitle),
                  const SizedBox(height: 10),
                  for (final p in spots)
                    if (p.id != spot.id)
                      PressFeedback(
                        onTap: () => _select(p),
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: AppSpace.minTap,
                          ),
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            '${formatDate(p.parkedAt)}, ${_time.format(p.parkedAt)} (${agoText(p.parkedAt)})',
                            style: AppText.body,
                          ),
                        ),
                      ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}
