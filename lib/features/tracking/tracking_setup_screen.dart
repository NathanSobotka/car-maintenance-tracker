import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../services/tracking.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/section_title.dart';
import '../garage/garage_models.dart';

/// Sets up Bluetooth trip tracking for one car (DESIGN.md, Phase 7 build
/// design): the four permissions, the car's Bluetooth device, the switch, and
/// a test trip for trying it without the car.
class TrackingSetupScreen extends StatefulWidget {
  const TrackingSetupScreen({super.key, required this.vehicleId});

  final int vehicleId;

  static Route<void> route(int vehicleId) => MaterialPageRoute<void>(
    builder: (_) => TrackingSetupScreen(vehicleId: vehicleId),
  );

  @override
  State<TrackingSetupScreen> createState() => _TrackingSetupScreenState();
}

const Map<TrackingNeed, (String, String)> _needText = {
  TrackingNeed.bluetooth: (
    'Nearby devices',
    'Lets CarVitals see when the phone connects to the car.',
  ),
  TrackingNeed.locationAlways: (
    'Location, all the time',
    'Measures the drive with GPS while the phone is in your pocket. Choose "Allow all the time".',
  ),
  TrackingNeed.battery: (
    'Battery unrestricted',
    'Without this, Android may refuse to start tracking when the app is closed.',
  ),
  TrackingNeed.notifications: (
    'Notifications',
    'Shows "Tracking a drive" while a drive is measured.',
  ),
};

class _TrackingSetupScreenState extends State<TrackingSetupScreen>
    with WidgetsBindingObserver {
  Map<TrackingNeed, bool>? _status;
  List<PairedDevice>? _devices;
  bool _devicesLoaded = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    super.dispose();
  }

  // Back from the system settings page: read everything again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final scope = AppScope.of(context);
    try {
      final status = await scope.trackingPermissions.status();
      final devices = await scope.tracking.pairedDevices();
      scope.activeTrip.value = await scope.tracking.activeTrip();
      if (!mounted) return;
      setState(() {
        _status = status;
        _devices = devices;
        _devicesLoaded = true;
      });
    } catch (e) {
      debugPrint('CarVitals: tracking setup refresh failed: $e');
    }
    _syncPoll();
  }

  /// While a test trip runs, read its distance every few seconds.
  void _syncPoll() {
    if (!mounted) return;
    final running = AppScope.of(context).activeTrip.value != null;
    if (running && _poll == null) {
      _poll = Timer.periodic(const Duration(seconds: 5), (_) async {
        if (!mounted) return;
        final scope = AppScope.of(context);
        scope.activeTrip.value = await scope.tracking.activeTrip();
        _syncPoll();
      });
    } else if (!running) {
      _poll?.cancel();
      _poll = null;
    }
  }

  Future<void> _ask(TrackingNeed need) async {
    await AppScope.of(context).trackingPermissions.request(need);
    await _refresh();
  }

  Future<void> _pick(VehicleSummary v, PairedDevice d) async {
    final scope = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // One device belongs to one car. Unlink it from any other car first.
    for (final other
        in scope.garage.data?.vehicles ?? const <VehicleSummary>[]) {
      if (other.id != v.id && other.row.bluetoothAddress == d.address) {
        await scope.db.setTracking(other.id, trackingMode: 'manual');
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('${d.name} was unlinked from ${other.shortName}.'),
            ),
          );
      }
    }
    await scope.db.setTracking(
      v.id,
      trackingMode: v.row.trackingMode,
      bluetoothName: d.name,
      bluetoothAddress: d.address,
    );
  }

  Future<void> _setOn(VehicleSummary v, bool on) async {
    final scope = AppScope.of(context);
    await scope.db.setTracking(
      v.id,
      trackingMode: on ? 'bluetooth' : 'manual',
      bluetoothName: v.row.bluetoothName,
      bluetoothAddress: v.row.bluetoothAddress,
    );
  }

  Future<void> _testTrip(VehicleSummary v, bool running) async {
    final scope = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (running) {
        await scope.tracking.endTrip();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Test trip ended. It is in the Trips list, marked Test.',
              ),
            ),
          );
      } else {
        await scope.tracking.startTestTrip(v.id, v.shortName);
      }
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Could not start the test trip: $e')),
        );
    }
    // The service saves its first state right away; give it a moment.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    // Its own Scaffold: from Settings it opens on the root navigator, above
    // the app shell, so it needs a Material (for the Switch) and a safe area.
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([scope.garage, scope.activeTrip]),
          builder: (context, _) {
            final v = scope.garage.data?.vehicleById(widget.vehicleId);
            if (v == null) return const SizedBox.shrink();
            final status = _status;
            final missing = status == null
                ? const <TrackingNeed>[]
                : [
                    for (final n in TrackingNeed.values)
                      if (status[n] != true) n,
                  ];
            final on = v.row.trackingMode == 'bluetooth';
            final active = scope.activeTrip.value;
            final testRunning =
                active != null && active.isTest && active.vehicleId == v.id;
            final otherRunning = active != null && !testRunning;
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
                    constraints: const BoxConstraints(
                      minHeight: AppSpace.minTap,
                    ),
                    alignment: Alignment.centerLeft,
                    child: Text('Back', style: AppText.link),
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text('Mileage tracking', style: AppText.detailTitle),
                ),
                const SizedBox(height: 6),
                Text(
                  'While the phone is connected to ${v.shortName}’s Bluetooth, CarVitals '
                  'measures the drive with GPS and adds it to the estimated mileage. '
                  'GPS is not the odometer, so typing the real number now and then corrects it.',
                  style: AppText.body,
                ),
                const SectionTitle('1. Permissions'),
                _Card(
                  children: [
                    for (var i = 0; i < TrackingNeed.values.length; i++)
                      _NeedRow(
                        title: _needText[TrackingNeed.values[i]]!.$1,
                        detail: _needText[TrackingNeed.values[i]]!.$2,
                        granted: status?[TrackingNeed.values[i]],
                        divider: i > 0,
                        onAsk: () => _ask(TrackingNeed.values[i]),
                      ),
                  ],
                ),
                const SectionTitle('2. The car’s Bluetooth'),
                if (_devicesLoaded && _devices == null)
                  Text(
                    'Turn on Nearby devices above to see the paired devices.',
                    style: AppText.body,
                  )
                else if (_devicesLoaded && _devices!.isEmpty)
                  Text(
                    'No paired devices. Pair the phone with the car in Android’s Bluetooth settings first.',
                    style: AppText.body,
                  )
                else if (_devices != null)
                  _Card(
                    children: [
                      for (var i = 0; i < _devices!.length; i++)
                        _DeviceRow(
                          device: _devices![i],
                          selected:
                              _devices![i].address == v.row.bluetoothAddress,
                          divider: i > 0,
                          onTap: () => _pick(v, _devices![i]),
                        ),
                    ],
                  ),
                const SectionTitle('3. Track this car'),
                _Card(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Track mileage with Bluetooth',
                                  style: AppText.rowTitle,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  v.row.bluetoothAddress == null
                                      ? 'Pick the car’s Bluetooth first.'
                                      : on
                                      ? 'On. Drives with ${v.row.bluetoothName} are measured.'
                                      : 'Off. Mileage is what you type.',
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: on,
                            activeThumbColor: AppColors.onPrimary,
                            activeTrackColor: AppColors.primary,
                            onChanged: v.row.bluetoothAddress == null && !on
                                ? null
                                : (value) => _setOn(v, value),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (on && missing.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Tracking is on, but ${missing.length == 1 ? 'one permission is' : '${missing.length} permissions are'} '
                    'still off, so drives may be missed.',
                    style: AppText.body.copyWith(color: AppColors.warningText),
                  ),
                ],
                const SectionTitle('Test tracking'),
                Text(
                  'Try it without the car: start a test trip, walk or drive a little, then end it. '
                  'Test trips show in the Trips list and never count toward the mileage.',
                  style: AppText.body,
                ),
                const SizedBox(height: 12),
                if (testRunning)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'Test trip running: ${active.miles.toStringAsFixed(2)} mi so far.',
                      key: const ValueKey('test-trip-miles'),
                      style: AppText.rowTitle,
                    ),
                  ),
                if (otherRunning)
                  Text(
                    'A drive is being measured now. End it before a test trip.',
                    style: AppText.body,
                  )
                else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SoftButton(
                      label: testRunning ? 'End test trip' : 'Start test trip',
                      onTap:
                          status != null &&
                              status[TrackingNeed.locationAlways] != true &&
                              !testRunning
                          ? null
                          : () => _testTrip(v, testRunning),
                    ),
                  ),
                if (status != null &&
                    status[TrackingNeed.locationAlways] != true &&
                    !testRunning)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Turn on Location above first.',
                      style: AppText.caption,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border, width: AppSpace.borderWidth),
      borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

BoxDecoration? _divider(bool on) => on
    ? BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.border, width: AppSpace.borderWidth),
        ),
      )
    : null;

class _NeedRow extends StatelessWidget {
  const _NeedRow({
    required this.title,
    required this.detail,
    required this.granted,
    required this.divider,
    required this.onAsk,
  });

  final String title;
  final String detail;
  final bool? granted;
  final bool divider;
  final VoidCallback onAsk;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: _divider(divider),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.rowTitle),
              const SizedBox(height: 2),
              Text(detail, style: AppText.caption),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (granted == true)
          Semantics(
            label: 'On',
            child: Icon(Icons.check_circle, color: AppColors.successText),
          )
        else if (granted == false)
          SoftButton(label: 'Turn on', onTap: onAsk),
      ],
    ),
  );
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.device,
    required this.selected,
    required this.divider,
    required this.onTap,
  });

  final PairedDevice device;
  final bool selected;
  final bool divider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: PressFeedback(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpace.minTap),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: _divider(divider),
        child: Row(
          children: [
            Expanded(child: Text(device.name, style: AppText.rowTitle)),
            if (selected)
              Icon(Icons.check, size: 22, color: AppColors.primaryText),
          ],
        ),
      ),
    ),
  );
}
