import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/database.dart';

void main() {
  // The database seeds the catalog from an asset the first time it opens.
  WidgetsFlutterBinding.ensureInitialized();
  runApp(CarVitalsApp(db: AppDatabase()));
}
