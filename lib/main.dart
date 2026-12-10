import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'background.dart';
import 'data/database.dart';
import 'features/garage/garage_repository.dart';

Future<void> main() async {
  // The database seeds the catalog from an asset the first time it opens.
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  // The saved theme is read before the first frame, so a dark theme never
  // flashes light while it loads.
  final mode = themeModeFromSetting(await db.setting(SettingKeys.themeMode));
  runApp(CarVitalsApp(db: db, initialThemeMode: mode));
}

/// Started by BackgroundRefresh.kt when a drive ends with the app closed.
/// Kept here so the release build keeps it.
@pragma('vm:entry-point')
Future<void> backgroundMain() => backgroundRefresh();
