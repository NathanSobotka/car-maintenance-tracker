import 'dart:convert';

import 'package:drift/drift.dart';

import 'database.dart';

/// Loads the JSON made by tools/build_catalog.py into the catalog tables.
/// Safe to run more than once: rows that already exist are skipped.
Future<void> seedCatalog(AppDatabase db, String jsonText) async {
  final data = jsonDecode(jsonText) as Map<String, dynamic>;
  final makes = data['makes'] as List<dynamic>;

  await db.transaction(() async {
    for (final make in makes) {
      final makeName = make['name'] as String;

      await db.into(db.carMakes).insert(
            CarMakesCompanion.insert(name: makeName),
            mode: InsertMode.insertOrIgnore,
          );
      final makeRow = await (db.select(db.carMakes)
            ..where((t) => t.name.equals(makeName)))
          .getSingle();

      for (final model in make['models'] as List<dynamic>) {
        final modelName = model['name'] as String;

        await db.into(db.carModels).insert(
              CarModelsCompanion.insert(
                makeId: makeRow.id,
                name: modelName,
                yearStart: model['yearStart'] as int,
                yearEnd: Value(model['yearEnd'] as int?),
              ),
              mode: InsertMode.insertOrIgnore,
            );
        final modelRow = await (db.select(db.carModels)
              ..where(
                (t) => t.makeId.equals(makeRow.id) & t.name.equals(modelName),
              ))
            .getSingle();

        await db.batch((batch) {
          batch.insertAll(
            db.carTrims,
            [
              for (final trim in model['trims'] as List<dynamic>)
                CarTrimsCompanion.insert(
                  modelId: modelRow.id,
                  name: trim as String,
                ),
            ],
            mode: InsertMode.insertOrIgnore,
          );
        });
      }
    }
  });
}
