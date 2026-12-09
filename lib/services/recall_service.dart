import 'package:drift/drift.dart' show Value;

import '../data/database.dart';
import '../features/garage/garage_repository.dart' show SettingKeys;
import 'nhtsa_service.dart';

/// A car to check, with the names NHTSA needs.
class RecallTarget {
  const RecallTarget({
    required this.vehicleId,
    required this.name,
    required this.make,
    required this.model,
    required this.year,
  });

  final int vehicleId;

  /// What to call the car in a notification.
  final String name;
  final String make;
  final String model;
  final int year;
}

/// The result of checking one car.
class RecallCheck {
  const RecallCheck({
    required this.target,
    required this.added,
    required this.failure,
  });

  final RecallTarget target;

  /// Recalls never seen for this car before.
  final List<Recall> added;

  /// Why the check could not finish (offline and so on), or null. The last
  /// saved list stays as it was.
  final String? failure;

  bool get ok => failure == null;
}

/// Looks up recalls and keeps the saved list current. The recalls service
/// answers by make, model and year, so a recall here means "this kind of car
/// has one". Only the owner can say their own car was repaired, so every
/// recall can be marked Fixed or Dismissed.
class RecallService {
  RecallService(this._db, this._nhtsa, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final NhtsaService _nhtsa;
  final DateTime Function() _clock;

  /// How old a check may be before the app opening asks again.
  static const Duration recheckAfter = Duration(days: 1);

  /// Checks one car now. A failure keeps what was saved before.
  Future<RecallCheck> check(RecallTarget target) async {
    try {
      final found = await _nhtsa.recallsFor(
        make: target.make,
        model: target.model,
        year: target.year,
      );
      final added = await _db.mergeRecalls(target.vehicleId, [
        for (final r in found)
          RecallsCompanion.insert(
            vehicleId: target.vehicleId,
            campaignNumber: r.campaignNumber,
            component: Value(r.component),
            summary: Value(r.summary),
            consequence: Value(r.consequence),
            remedy: Value(r.remedy),
            manufacturer: Value(r.manufacturer),
            parkIt: Value(r.parkIt),
            reportDate: Value(r.reportDate),
          ),
      ]);
      await _db.setSetting(
        SettingKeys.recallChecked(target.vehicleId),
        _clock().toIso8601String(),
      );
      return RecallCheck(target: target, added: added, failure: null);
    } on LookupException catch (e) {
      return RecallCheck(target: target, added: const [], failure: e.message);
    }
  }

  /// Checks every car whose last check is older than [recheckAfter], one
  /// after another so NHTSA is not hit in parallel. Returns the checks made.
  Future<List<RecallCheck>> checkDue(List<RecallTarget> targets) async {
    final done = <RecallCheck>[];
    for (final t in targets) {
      final last = await _db.setting(SettingKeys.recallChecked(t.vehicleId));
      final at = last == null ? null : DateTime.tryParse(last);
      if (at != null && _clock().difference(at) < recheckAfter) continue;
      done.add(await check(t));
    }
    return done;
  }
}

/// The notification text for a check that found new recalls, or null.
({String title, String body})? recallNotification(RecallCheck check) {
  final added = check.added;
  if (added.isEmpty) return null;
  final name = check.target.name;
  final park = added.any((r) => r.parkIt);
  final title = park
      ? 'Do not drive: recall for your $name'
      : added.length == 1
          ? 'New recall for your $name'
          : '${added.length} new recalls for your $name';
  final first = added.first.component.trim();
  final body = added.length == 1 && first.isNotEmpty
      ? '${_sentence(first)} Tap to read it.'
      : 'Tap to see what they are.';
  return (title: title, body: body);
}

String _sentence(String component) {
  final lower = component.toLowerCase();
  final text = lower.isEmpty ? lower : lower[0].toUpperCase() + lower.substring(1);
  return text.endsWith('.') ? text : '$text.';
}
