import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'data/database.dart';
import 'data/receipt_storage.dart';
import 'features/garage/garage_repository.dart';
import 'features/garage/home_screen.dart';
import 'features/garage/update_mileage_sheet.dart';
import 'features/garage/vehicle_detail_screen.dart';
import 'features/reminders/reminders_screen.dart';
import 'features/settings/settings_screen.dart';
import 'logic/reminder_engine.dart';
import 'notifications/reminder_notifier.dart';
import 'ui/theme/app_theme.dart';
import 'ui/widgets/app_bottom_bar.dart';

class CarVitalsApp extends StatefulWidget {
  const CarVitalsApp({
    super.key,
    required this.db,
    this.receipts,
    this.notifier,
  });

  final AppDatabase db;

  /// Null uses the phone's camera and gallery. Tests pass a fake.
  final ReceiptStorage? receipts;

  /// Null uses Android notifications. Tests pass a fake.
  final ReminderNotifier? notifier;

  @override
  State<CarVitalsApp> createState() => _CarVitalsAppState();
}

class _CarVitalsAppState extends State<CarVitalsApp> {
  late final GarageStore _garage =
      GarageStore(GarageRepository(widget.db));
  late final ReceiptStorage _receipts =
      widget.receipts ?? DeviceReceiptStorage();
  late final ReminderNotifier _notifier =
      widget.notifier ?? DeviceReminderNotifier();
  late final ReminderScheduler _scheduler = ReminderScheduler(_notifier);
  final ValueNotifier<String?> _taps = ValueNotifier<String?>(null);
  bool _notificationsReady = false;

  /// Settings key: the notification prompt has been shown once.
  static const String _askedKey = 'notifications_asked';

  @override
  void initState() {
    super.initState();
    _garage.addListener(_reschedule);
    _startNotifications();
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

  void _reschedule() {
    final data = _garage.data;
    if (!_notificationsReady || data == null) return;
    _scheduler.update(data.notifyInputs, nudgeEnabled: data.nudgeEnabled);
    if (data.vehicles.isNotEmpty) _askOnce();
  }

  @override
  void dispose() {
    _garage.removeListener(_reschedule);
    _scheduler.dispose();
    _garage.dispose();
    _taps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      db: widget.db,
      garage: _garage,
      receipts: _receipts,
      notifier: _notifier,
      notificationTaps: _taps,
      child: MaterialApp(
        title: 'CarVitals',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AppShell(),
      ),
    );
  }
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
    if (parts[0] == NotificationTarget.updateMileage.name) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _garageNavigator.currentContext;
        if (ctx != null) showUpdateMileageSheet(ctx, vehicle);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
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
