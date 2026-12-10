import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'data/database.dart';
import 'data/receipt_storage.dart';
import 'features/garage/garage_repository.dart';
import 'features/garage/home_screen.dart';
import 'features/garage/update_mileage_sheet.dart';
import 'features/garage/add_service_screen.dart';
import 'features/garage/vehicle_detail_screen.dart';
import 'features/tracking/parking_screen.dart';
import 'features/widgets/widgets_screen.dart';
import 'features/reminders/reminders_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/specs/recalls_screen.dart';
import 'features/specs/spec_actions.dart';
import 'logic/reminder_engine.dart';
import 'notifications/reminder_notifier.dart';
import 'services/car_photo.dart';
import 'services/epa_service.dart';
import 'services/lookups.dart';
import 'services/nhtsa_service.dart';
import 'services/recall_service.dart';
import 'services/device_permissions.dart';
import 'services/tracking.dart';
import 'ui/theme/app_theme.dart';
import 'ui/widgets/app_bottom_bar.dart';
import 'widgets_home/home_widgets.dart';

class CarVitalsApp extends StatefulWidget {
  const CarVitalsApp({
    super.key,
    required this.db,
    this.receipts,
    this.carPhotos,
    this.notifier,
    this.lookups,
    this.tracking,
    this.trackingPermissions,
    this.homeWidgetBridge,
    this.widgetPainter,
    this.initialThemeMode = ThemeMode.system,
  });

  final AppDatabase db;

  /// Null uses the phone's camera and gallery. Tests pass a fake.
  final ReceiptStorage? receipts;

  /// Null uses the phone's camera, cropper and on device cutout. Tests pass a fake.
  final CarPhotoService? carPhotos;

  /// Null uses Android notifications. Tests pass a fake.
  final ReminderNotifier? notifier;

  /// Null uses the real NHTSA and EPA services. Tests pass fakes.
  final Lookups? lookups;

  /// Null uses the Kotlin tracking side and the phone's permissions.
  final TrackingBridge? tracking;
  final TrackingPermissions? trackingPermissions;

  /// Null uses the Kotlin home screen widget side. Tests pass a fake.
  final HomeWidgetBridge? homeWidgetBridge;
  final WidgetPainter? widgetPainter;

  /// The saved theme, read before the first frame.
  final ThemeMode initialThemeMode;

  @override
  State<CarVitalsApp> createState() => _CarVitalsAppState();
}

class _CarVitalsAppState extends State<CarVitalsApp>
    with WidgetsBindingObserver {
  late ThemeMode _mode = widget.initialThemeMode;
  late final GarageStore _garage =
      GarageStore(GarageRepository(widget.db));
  late final ReceiptStorage _receipts =
      widget.receipts ?? DeviceReceiptStorage();
  late final CarPhotoService _carPhotos =
      widget.carPhotos ?? DeviceCarPhotoService();
  late final ReminderNotifier _notifier =
      widget.notifier ?? DeviceReminderNotifier();
  late final ReminderScheduler _scheduler = ReminderScheduler(_notifier);
  late final Lookups _lookups = widget.lookups ??
      Lookups(
        nhtsa: NhtsaService(),
        epa: EpaService(),
        recalls: RecallService(widget.db, NhtsaService()),
      );
  bool _recallsRunning = false;
  late final TrackingBridge _tracking = widget.tracking ?? ChannelTrackingBridge();
  late final TrackingPermissions _trackingPermissions =
      widget.trackingPermissions ?? DeviceTrackingPermissions();
  final ValueNotifier<ActiveTrip?> _activeTrip = ValueNotifier<ActiveTrip?>(null);
  StreamSubscription<void>? _trackingEvents;
  late final HomeWidgetBridge _widgetBridge =
      widget.homeWidgetBridge ?? ChannelHomeWidgetBridge();
  late final HomeWidgetService _homeWidgets = HomeWidgetService(
    db: widget.db,
    garage: _garage,
    bridge: _widgetBridge,
    painter: widget.widgetPainter ?? FileWidgetPainter(),
  );
  StreamSubscription<void>? _widgetsChanged;
  StreamSubscription<Map<String, Object?>>? _widgetsOpened;
  Timer? _widgetTimer;
  final GlobalKey<NavigatorState> _rootNavigator = GlobalKey<NavigatorState>();
  String? _linksSent;
  bool _importing = false;

  /// Cars already asked about since the app last came to the front, so a
  /// failure (offline) does not retry on every change to the data.
  final Set<int> _recallsTried = {};
  final ValueNotifier<String?> _taps = ValueNotifier<String?>(null);
  bool _notificationsReady = false;
  Timer? _milestoneTimer;

  /// Settings key: the notification prompt has been shown once.
  static const String _askedKey = 'notifications_asked';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _garage.addListener(_onGarageChanged);
    _startNotifications();
    _trackingEvents = _tracking.eventsReady.listen((_) => _syncTracking());
    _syncTracking();
    _widgetsChanged = _widgetBridge.changed.listen((_) => _homeWidgets.sync());
    _widgetsOpened = _widgetBridge.opened.listen(_openFromWidget);
    _startWidgets();
  }

  Future<void> _startWidgets() async {
    try {
      final first = await _widgetBridge.initial();
      if (first != null && mounted) _openFromWidget(first);
    } catch (e) {
      debugPrint('CarVitals: widget start failed: $e');
    }
  }

  /// A widget was tapped, or placed or reconfigured on the home screen.
  void _openFromWidget(Map<String, Object?> m) {
    final configure = m['configure'];
    if (configure is int) {
      // Wait for the widget list, so the editor knows the widget's size.
      _homeWidgets.sync().then((_) {
        _rootNavigator.currentState?.push(
          WidgetEditorScreen.route(widgetId: configure, fromLauncher: true),
        );
      });
      return;
    }
    final tap = m['tap'];
    if (tap is String && tap.isNotEmpty) _taps.value = tap;
  }

  /// Redraws the home screen widgets shortly after the data settles.
  void _scheduleWidgets() {
    _widgetTimer?.cancel();
    _widgetTimer = Timer(const Duration(milliseconds: 600), _homeWidgets.sync);
  }

  Future<void> _startNotifications() async {
    try {
      final launchPayload =
          await _notifier.init(onTap: (payload) => _taps.value = payload);
      if (!mounted) return;
      _notificationsReady = true;
      if (launchPayload != null) _taps.value = launchPayload;
      _reschedule();
    } catch (e) {
      debugPrint('CarVitals: notifications could not start: $e');
    }
  }

  /// Asks for notification permission once, the first time there is a car
  /// to remind about.
  Future<void> _askOnce() async {
    if (await widget.db.setting(_askedKey) != null) return;
    await widget.db.setSetting(_askedKey, 'true');
    if (!await _notifier.areEnabled()) await _notifier.requestPermission();
  }

  // Follow phone: the phone's light or dark switch applies at once.
  @override
  void didChangePlatformBrightness() {
    if (_mode == ThemeMode.system && mounted) setState(() {});
  }

  /// A check runs when the garage first loads and each time the app comes
  /// back to the front, and skips cars checked in the last day.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncTracking();
      _scheduleWidgets();
      _recallsTried.clear();
      _checkRecalls();
    }
  }

  Future<void> _checkRecalls() async {
    final data = _garage.data;
    if (_recallsRunning || data == null) return;
    final targets = [
      for (final v in data.vehicles)
        if (!_recallsTried.contains(v.id)) ?recallTargetFor(v),
    ];
    if (targets.isEmpty) return;
    _recallsRunning = true;
    _recallsTried.addAll([for (final t in targets) t.vehicleId]);
    try {
      for (final check in await _lookups.recalls.checkDue(targets)) {
        final note = recallNotification(check);
        if (note == null) continue;
        await _notifier.showRecallAlert(
          id: 0x5ec00000 + check.target.vehicleId,
          title: note.title,
          body: note.body,
          payload: 'recalls:${check.target.vehicleId}',
        );
      }
    } catch (e) {
      // A recall check must never break the app.
      debugPrint('CarVitals: recall check failed: $e');
    } finally {
      _recallsRunning = false;
    }
  }

  /// Saves finished trips and parking spots from the tracking side, and
  /// refreshes the drive in progress. Never throws: tracking must not break
  /// the app.
  Future<void> _syncTracking() async {
    if (_importing) return;
    _importing = true;
    try {
      await importTrackingEvents(widget.db, _tracking);
      _activeTrip.value = await _tracking.activeTrip();
    } catch (e) {
      debugPrint('CarVitals: tracking sync failed: $e');
    } finally {
      _importing = false;
    }
  }

  /// Tells the tracking side which Bluetooth devices belong to which car:
  /// owned cars in Bluetooth mode with a device picked. Sent only on change.
  Future<void> _sendLinks() async {
    final data = _garage.data;
    if (data == null) return;
    final links = [
      for (final v in data.vehicles)
        if (v.row.trackingMode == 'bluetooth' && v.row.bluetoothAddress != null)
          TrackingLink(address: v.row.bluetoothAddress!, vehicleId: v.id, name: v.shortName),
    ];
    final signature = links.map((l) => '${l.address}|${l.vehicleId}|${l.name}').join(';');
    if (signature == _linksSent) return;
    try {
      await _tracking.setLinks(links);
      _linksSent = signature;
    } catch (e) {
      debugPrint('CarVitals: could not send Bluetooth links: $e');
    }
  }

  void _onGarageChanged() {
    final mode = _garage.data?.themeMode;
    if (mode != null && mode != _mode) setState(() => _mode = mode);
    _reschedule();
    _checkRecalls();
    _sendLinks();
    _scheduleWidgets();
  }

  Brightness get _brightness => switch (_mode) {
        ThemeMode.light => Brightness.light,
        ThemeMode.dark => Brightness.dark,
        ThemeMode.system =>
          WidgetsBinding.instance.platformDispatcher.platformBrightness,
      };

  void _reschedule() {
    final data = _garage.data;
    if (!_notificationsReady || data == null) return;
    _scheduler.update(data.notifyInputs, nudgeEnabled: data.nudgeEnabled);
    // The oil change countdown (250, 100, 25 mi left), after a save settles.
    _milestoneTimer?.cancel();
    _milestoneTimer = Timer(ReminderScheduler.debounce, () {
      final latest = _garage.data;
      if (latest != null) sendMileageMilestones(widget.db, _notifier, latest.notifyInputs);
    });
    if (data.vehicles.isNotEmpty) _askOnce();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _garage.removeListener(_onGarageChanged);
    _scheduler.dispose();
    _milestoneTimer?.cancel();
    _garage.dispose();
    _taps.dispose();
    _trackingEvents?.cancel();
    _widgetsChanged?.cancel();
    _widgetsOpened?.cancel();
    _widgetTimer?.cancel();
    _homeWidgets.dispose();
    _activeTrip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = _brightness == Brightness.dark;
    // Set before the screens build, so every token below reads this palette.
    AppColors.use(dark ? AppPalette.dark : AppPalette.light);
    return AppScope(
      db: widget.db,
      garage: _garage,
      receipts: _receipts,
      carPhotos: _carPhotos,
      notifier: _notifier,
      lookups: _lookups,
      tracking: _tracking,
      trackingPermissions: _trackingPermissions,
      activeTrip: _activeTrip,
      notificationTaps: _taps,
      homeWidgets: _homeWidgets,
      homeWidgetBridge: _widgetBridge,
      child: MaterialApp(
        navigatorKey: _rootNavigator,
        title: 'CarVitals',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        // Our colors switch at once, so the Material parts must too.
        themeAnimationDuration: Duration.zero,
        builder: (context, child) =>
            PaletteRefresh(dark: dark, child: child ?? const SizedBox()),
        home: const AppShell(),
      ),
    );
  }
}

/// Rebuilds every widget below it when the theme flips. Widgets read their
/// colors from [AppColors] inside `build`, which Flutter does not track, so
/// without this an open screen would keep its old colors until it next rebuilt.
class PaletteRefresh extends StatefulWidget {
  const PaletteRefresh({super.key, required this.dark, required this.child});

  final bool dark;
  final Widget child;

  @override
  State<PaletteRefresh> createState() => _PaletteRefreshState();
}

class _PaletteRefreshState extends State<PaletteRefresh> {
  @override
  void didUpdateWidget(PaletteRefresh old) {
    super.didUpdateWidget(old);
    if (old.dark == widget.dark) return;
    void dirty(Element element) {
      element.markNeedsBuild();
      element.visitChildren(dirty);
    }

    (context as Element).visitChildren(dirty);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The bottom bar plus one body per tab. The Garage tab has its own Navigator
/// so the bar stays put when a vehicle opens, as in the detail mockup.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<NavigatorState> _garageNavigator = GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _remindersNavigator =
      GlobalKey<NavigatorState>();
  int _tab = 0;
  ValueNotifier<String?>? _taps;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final taps = AppScope.of(context).notificationTaps;
    if (taps != _taps) {
      _taps?.removeListener(_onTap);
      _taps = taps..addListener(_onTap);
      // A tap that launched the app may have arrived before this screen.
      if (taps.value != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _onTap());
      }
    }
  }

  @override
  void dispose() {
    _taps?.removeListener(_onTap);
    super.dispose();
  }

  /// Opens the car a tapped notification is about, and for the mileage nudge
  /// also the Update mileage sheet. Payloads look like "vehicle:3".
  void _onTap() {
    final payload = _taps?.value;
    if (payload == null) return;
    final parts = payload.split(':');
    final id = parts.length == 2 ? int.tryParse(parts[1]) : null;
    final navigator = _garageNavigator.currentState;
    if (id == null || navigator == null) return;
    _taps!.value = null;

    final store = AppScope.of(context).garage;
    final vehicle = store.data?.vehicleById(id);
    if (vehicle == null) return; // deleted since
    setState(() => _tab = 0);
    navigator
      ..popUntil((route) => route.isFirst)
      ..push(VehicleDetailScreen.route(id));
    if (parts[0] == 'recalls') {
      navigator.push(RecallsScreen.route(id));
    }
    if (parts[0] == 'parked') {
      navigator.push(ParkingScreen.route(id));
    }
    if (parts[0] == 'log') {
      navigator.push(AddServiceScreen.route(vehicle));
    }
    if (parts[0] == NotificationTarget.updateMileage.name) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _garageNavigator.currentContext;
        if (ctx != null) showUpdateMileageSheet(ctx, vehicle);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Light icons on a dark theme, dark icons on a light one.
    final icons = Theme.of(context).brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: icons,
      ),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    // System back pops a vehicle before it leaves the app.
                    NavigatorPopHandler(
                      onPopWithResult: (_) =>
                          _garageNavigator.currentState?.maybePop(),
                      child: Navigator(
                        key: _garageNavigator,
                        onGenerateRoute: (_) => MaterialPageRoute<void>(
                          builder: (_) => const HomeScreen(),
                        ),
                      ),
                    ),
                    NavigatorPopHandler(
                      onPopWithResult: (_) =>
                          _remindersNavigator.currentState?.maybePop(),
                      child: Navigator(
                        key: _remindersNavigator,
                        onGenerateRoute: (_) => MaterialPageRoute<void>(
                          builder: (_) => const RemindersScreen(),
                        ),
                      ),
                    ),
                    const _TabPlaceholder(title: 'History'),
                    const SettingsScreen(),
                  ],
                ),
              ),
              AppBottomBar(
                selectedIndex: _tab,
                onSelected: (i) {
                  if (i == _tab) {
                    // Tapping the open tab again returns to its list.
                    final nav = switch (i) {
                      0 => _garageNavigator,
                      1 => _remindersNavigator,
                      _ => null,
                    };
                    nav?.currentState?.popUntil((route) => route.isFirst);
                  }
                  setState(() => _tab = i);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Screens for tabs that PLAN.md builds later.
class _TabPlaceholder extends StatelessWidget {
  const _TabPlaceholder({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screenSide,
        AppSpace.homeTop,
        AppSpace.screenSide,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: AppText.screenTitle),
          ),
          const SizedBox(height: 2),
          Text('Not built yet.', style: AppText.body),
        ],
      ),
    );
  }
}
