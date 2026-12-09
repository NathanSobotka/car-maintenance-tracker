import 'package:car_tracker/data/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('first open seeds the catalog and starts with no vehicles', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await db.allMakes(), hasLength(27));
    expect(await db.watchVehicles().first, isEmpty);
  });
}
