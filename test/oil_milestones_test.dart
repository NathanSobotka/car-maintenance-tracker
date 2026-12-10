import 'package:car_vitals/logic/reminder_engine.dart';
import 'package:flutter_test/flutter_test.dart';

VehicleNotifyInput rogue({
  required int milesLeft,
  int? estimatedMilesLeft,
  int due = 107500,
  String type = oilChangeType,
  bool notLogged = false,
}) =>
    VehicleNotifyInput(
      name: 'Rogue',
      manualMileage: false,
      due: VehicleDue(
        vehicleId: 1,
        average: null,
        latestReading: null,
        items: [
          DueItem(
            kind: DueKind.schedule,
            sourceId: 7,
            vehicleId: 1,
            serviceType: type,
            urgency: Urgency.dueSoon,
            notLogged: notLogged,
            dueMileage: due,
            milesLeft: milesLeft,
            estimatedMilesLeft: estimatedMilesLeft,
          ),
        ],
      ),
    );

/// Runs the countdown the way the app does: sends, then remembers.
List<MilestoneAlert> run(VehicleNotifyInput car, Map<String, int> sent) {
  final alerts = milestoneAlerts(vehicles: [car], sent: sent);
  for (final a in alerts) {
    sent[a.key] = a.threshold;
  }
  return alerts;
}

void main() {
  test('a Glovebox paper gets a notice 30 days before and on the day', () {
    final plan = planNotifications(
      vehicles: const [],
      now: DateTime(2027, 1, 1),
      nudgeEnabled: true,
      expiries: [
        ExpiryInput(title: 'Registration', date: DateTime(2027, 3, 15), vehicleId: 1, carName: 'Rogue'),
        ExpiryInput(title: 'Old card', date: DateTime(2026, 6, 1)),
      ],
    );
    expect(plan.map((n) => n.at), [DateTime(2027, 2, 13, 9), DateTime(2027, 3, 15, 9)]);
    expect(plan.first.title, 'Registration expires in 30 days');
    expect(plan.first.body, startsWith('Rogue: expires Mar 15.'));
    expect(plan.first.payload, 'glovebox:1');
  });

  test('one alert each at 250, 100 and 25 miles left, never twice', () {
    final sent = <String, int>{};
    expect(run(rogue(milesLeft: 400), sent), isEmpty);

    final first = run(rogue(milesLeft: 248), sent);
    expect(first.single.threshold, 250);
    expect(first.single.title, 'Rogue: oil change in 248 mi');
    expect(first.single.body, 'The next oil change is due at 107,500 mi.');
    expect(run(rogue(milesLeft: 180), sent), isEmpty);

    expect(run(rogue(milesLeft: 99), sent).single.threshold, 100);
    expect(run(rogue(milesLeft: 60), sent), isEmpty);

    final last = run(rogue(milesLeft: 25), sent).single;
    expect(last.threshold, 25);
    expect(last.body, startsWith('Last reminder.'));
    expect(run(rogue(milesLeft: 10), sent), isEmpty);
  });

  test('passing several steps at once sends only the lowest', () {
    final sent = <String, int>{};
    expect(run(rogue(milesLeft: 20), sent).single.threshold, 25);
    expect(run(rogue(milesLeft: 15), sent), isEmpty);
  });

  test('trip miles count, marked as an estimate', () {
    final a = run(rogue(milesLeft: 400, estimatedMilesLeft: 240), {}).single;
    expect(a.threshold, 250);
    expect(a.title, 'Rogue: oil change in ~240 mi');
    expect(a.body, contains('estimated from recorded trips'));
  });

  test('a new oil change starts the countdown again', () {
    final sent = <String, int>{};
    run(rogue(milesLeft: 20), sent);
    expect(run(rogue(milesLeft: 240, due: 112500), sent).single.threshold, 250);
  });

  test('nothing at or past due, for other services, or when never logged', () {
    expect(run(rogue(milesLeft: 0), {}), isEmpty);
    expect(run(rogue(milesLeft: -50), {}), isEmpty);
    expect(run(rogue(milesLeft: 90, type: 'Tire rotation'), {}), isEmpty);
    expect(run(rogue(milesLeft: 90, notLogged: true), {}), isEmpty);
  });
}
