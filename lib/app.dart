import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'data/database.dart';
import 'data/receipt_storage.dart';
import 'features/garage/garage_repository.dart';
import 'features/garage/home_screen.dart';
import 'ui/theme/app_theme.dart';
import 'ui/widgets/app_bottom_bar.dart';

class CarVitalsApp extends StatefulWidget {
  const CarVitalsApp({super.key, required this.db, this.receipts});

  final AppDatabase db;

  /// Null uses the phone's camera and gallery. Tests pass a fake.
  final ReceiptStorage? receipts;

  @override
  State<CarVitalsApp> createState() => _CarVitalsAppState();
}

class _CarVitalsAppState extends State<CarVitalsApp> {
  late final GarageStore _garage =
      GarageStore(GarageRepository(widget.db));
  late final ReceiptStorage _receipts =
      widget.receipts ?? DeviceReceiptStorage();

  @override
  void dispose() {
    _garage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      db: widget.db,
      garage: _garage,
      receipts: _receipts,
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
  int _tab = 0;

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
                    const _TabPlaceholder(title: 'Reminders'),
                    const _TabPlaceholder(title: 'History'),
                    const _TabPlaceholder(title: 'Settings'),
                  ],
                ),
              ),
              AppBottomBar(
                selectedIndex: _tab,
                onSelected: (i) {
                  if (i == _tab && i == 0) {
                    // Tapping Garage again returns to the garage list.
                    _garageNavigator.currentState
                        ?.popUntil((route) => route.isFirst);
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
