import 'package:car_vitals/logic/reminder_engine.dart';
import 'package:flutter_test/flutter_test.dart';

ReadingPoint r(int miles, DateTime at) => ReadingPoint(miles, at);

VehicleInput car({
  int id = 1,
  int current = 48250,
  List<ReadingPoint> readings = const [],
  List<IntervalInput> intervals = const [],
  List<ServiceInput> services = const [],
  List<CustomReminderInput> custom = const [],
  int? estimated,
  DateTime? estimatedAt,
}) =>
    VehicleInput(
      id: id,
      currentMileage: current,
      readings: readings,
      intervals: intervals,
      services: services,
      customReminders: custom,
      estimatedMileage: estimated,
      estimatedAt: estimatedAt,
    );

void main() {
  group('dates', () {
    test('calendar days ignore daylight saving changes', () {
      // US clocks spring forward on Mar 8, 2026.
      expect(calendarDaysBetween(DateTime(2026, 3, 7, 23), DateTime(2026, 3, 9, 1)), 2);
      expect(calendarDaysBetween(DateTime(2026, 3, 9), DateTime(2026, 3, 7)), -2);
      expect(calendarDaysBetween(DateTime(2026, 5, 1, 23, 59), DateTime(2026, 5, 1)), 0);
    });

    test('adding months clamps to the end of the month', () {
      expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
      expect(addMonths(DateTime(2024, 1, 31), 1), DateTime(2024, 2, 29));
      expect(addMonths(DateTime(2024, 2, 29), 12), DateTime(2025, 2, 28));
      expect(addMonths(DateTime(2026, 11, 15), 3), DateTime(2027, 2, 15));
      expect(addMonths(DateTime(2026, 3, 31), -1), DateTime(2026, 2, 28));
      expect(addMonths(DateTime(2026, 6, 10), 0), DateTime(2026, 6, 10));
    });
  });

  group('daily average', () {
    final now = DateTime(2026, 5, 2);

    test('the DESIGN.md example: 750 miles in 30 days is 25 a day', () {
      final avg = computeDailyAverage(
        [r(47500, DateTime(2026, 4, 1)), r(48250, DateTime(2026, 5, 1))],
        now: now,
      )!;
      expect(avg.milesPerDay, closeTo(25, 0.001));
      expect(avg.stale, isFalse);
    });

    test('needs two readings at least 7 days apart', () {
      expect(computeDailyAverage([r(48250, DateTime(2026, 5, 1))], now: now),
          isNull);
      expect(
        computeDailyAverage(
          [r(48000, DateTime(2026, 4, 26)), r(48250, DateTime(2026, 5, 1))],
          now: now,
        ),
        isNull,
      );
      expect(computeDailyAverage([], now: now), isNull);
    });

    test('pairs the newest reading with the oldest one inside 90 days', () {
      final avg = computeDailyAverage(
        [
          r(40000, DateTime(2025, 12, 1)), // 151 days back: outside the window
          r(46000, DateTime(2026, 2, 1)), // 89 days back: the base
          r(47000, DateTime(2026, 3, 15)),
          r(48250, DateTime(2026, 5, 1)),
        ],
        now: now,
      )!;
      expect(avg.from.mileage, 46000);
      expect(avg.milesPerDay, closeTo(2250 / 89, 0.001));
    });

    test('falls back to an older reading when none is inside 90 days', () {
      final avg = computeDailyAverage(
        [r(45250, DateTime(2026, 1, 1)), r(48250, DateTime(2026, 5, 1))],
        now: now,
      )!;
      expect(avg.milesPerDay, closeTo(3000 / 120, 0.001));
    });

    test('in the fallback, uses the newest of the older readings', () {
      final avg = computeDailyAverage(
        [
          r(30000, DateTime(2025, 6, 1)),
          r(44000, DateTime(2025, 12, 1)),
          r(48250, DateTime(2026, 5, 1)),
        ],
        now: now,
      )!;
      expect(avg.from.mileage, 44000);
    });

    test('ignores readings more than a year apart', () {
      expect(
        computeDailyAverage(
          [r(30000, DateTime(2025, 1, 1)), r(48250, DateTime(2026, 5, 1))],
          now: now,
        ),
        isNull,
      );
    });

    test('a parked car gives zero, not null', () {
      final avg = computeDailyAverage(
        [r(48250, DateTime(2026, 3, 1)), r(48250, DateTime(2026, 5, 1))],
        now: now,
      )!;
      expect(avg.milesPerDay, 0);
    });

    test('an odometer that went backwards or an absurd rate gives null', () {
      expect(
        computeDailyAverage(
          [r(49000, DateTime(2026, 4, 1)), r(48250, DateTime(2026, 5, 1))],
          now: now,
        ),
        isNull,
      );
      expect(
        computeDailyAverage(
          [r(10000, DateTime(2026, 4, 1)), r(480000, DateTime(2026, 5, 1))],
          now: now,
        ),
        isNull,
      );
    });

    test('readings in any order give the same answer', () {
      final a = computeDailyAverage(
        [r(48250, DateTime(2026, 5, 1)), r(47500, DateTime(2026, 4, 1))],
        now: now,
      )!;
      expect(a.milesPerDay, closeTo(25, 0.001));
    });

    test('is stale after 60 days with no new reading', () {
      final readings = [
        r(47500, DateTime(2026, 4, 1)),
        r(48250, DateTime(2026, 5, 1)),
      ];
      expect(computeDailyAverage(readings, now: DateTime(2026, 6, 30))!.stale,
          isFalse);
      expect(computeDailyAverage(readings, now: DateTime(2026, 7, 1))!.stale,
          isTrue);
    });
  });

  group('estimated date', () {
    final avg = computeDailyAverage(
      [r(47500, DateTime(2026, 4, 1)), r(48250, DateTime(2026, 5, 1))],
      now: DateTime(2026, 5, 1),
    );

    test('the DESIGN.md example: 2,750 miles at 25 a day is Aug 19', () {
      expect(
        estimateDateForMileage(
          targetMileage: 51000,
          currentMileage: 48250,
          currentAt: DateTime(2026, 5, 1, 18, 30),
          average: avg,
        ),
        DateTime(2026, 8, 19),
      );
    });

    test('rounds a part day up, so the estimate is never early', () {
      expect(
        estimateDateForMileage(
          targetMileage: 48260,
          currentMileage: 48250,
          currentAt: DateTime(2026, 5, 1),
          average: avg,
        ),
        DateTime(2026, 5, 2),
      );
    });

    test('none when already there, no average, or not driven', () {
      expect(
        estimateDateForMileage(
          targetMileage: 48000,
          currentMileage: 48250,
          currentAt: DateTime(2026, 5, 1),
          average: avg,
        ),
        isNull,
      );
      expect(
        estimateDateForMileage(
          targetMileage: 51000,
          currentMileage: 48250,
          currentAt: DateTime(2026, 5, 1),
          average: null,
        ),
        isNull,
      );
      final parked = computeDailyAverage(
        [r(48250, DateTime(2026, 3, 1)), r(48250, DateTime(2026, 5, 1))],
        now: DateTime(2026, 5, 1),
      );
      expect(
        estimateDateForMileage(
          targetMileage: 51000,
          currentMileage: 48250,
          currentAt: DateTime(2026, 5, 1),
          average: parked,
        ),
        isNull,
      );
    });
  });

  group('due items', () {
    final now = DateTime(2026, 5, 1, 12);
    const oil = IntervalInput(
      id: 1,
      serviceType: 'Oil change',
      intervalMiles: 5000,
      intervalMonths: 6,
    );
    final readings = [
      r(47500, DateTime(2026, 4, 1)),
      r(48250, DateTime(2026, 5, 1)),
    ];

    test('a schedule item counts from the last matching service', () {
      final due = computeVehicleDue(
        car(
          readings: readings,
          intervals: [oil],
          services: [
            ServiceInput(
                serviceType: 'Oil change',
                date: DateTime(2026, 1, 10),
                mileage: 44000),
            ServiceInput(
                serviceType: 'oil change ', // case and spaces do not matter
                date: DateTime(2026, 3, 12),
                mileage: 45800),
            ServiceInput(
                serviceType: 'Tires',
                date: DateTime(2026, 4, 1),
                mileage: 47000),
          ],
        ),
        now: now,
      );
      final item = due.items.single;
      expect(item.notLogged, isFalse);
      expect(item.lastDone!.mileage, 45800);
      expect(item.dueMileage, 50800);
      expect(item.dueDate, DateTime(2026, 9, 12));
      expect(item.milesLeft, 2550);
      expect(item.estimatedDate, DateTime(2026, 8, 11)); // 2550 / 25 = 102 days
      expect(item.urgency, Urgency.ok);
      expect(item.effectiveDate, DateTime(2026, 8, 11)); // miles come first
      expect(item.milesComeFirst, isTrue);
      expect(item.progress, closeTo(2450 / 5000, 0.0001));
    });

    test('never logged: no due point, no status, sorted last', () {
      final due = computeVehicleDue(
        car(
          readings: readings,
          intervals: [
            oil,
            const IntervalInput(
                id: 2, serviceType: 'Tire rotation', intervalMiles: 5000),
          ],
          services: [
            ServiceInput(
                serviceType: 'Tire rotation',
                date: DateTime(2026, 4, 20),
                mileage: 48000),
          ],
        ),
        now: now,
      );
      expect(due.items.last.serviceType, 'Oil change');
      expect(due.items.last.notLogged, isTrue);
      expect(due.items.last.dueMileage, isNull);
      expect(due.items.last.urgency, Urgency.ok);
      expect(due.mostUrgent!.serviceType, 'Tire rotation');
    });

    test('due soon within 500 miles, overdue at or past the due mileage', () {
      VehicleDue at(int current) => computeVehicleDue(
            car(
              current: current,
              intervals: [
                const IntervalInput(
                    id: 1, serviceType: 'Oil change', intervalMiles: 5000),
              ],
              services: [
                ServiceInput(
                    serviceType: 'Oil change',
                    date: DateTime(2026, 4, 1),
                    mileage: 46000),
              ],
            ),
            now: now,
          );
      expect(at(50499).items.single.urgency, Urgency.ok);
      expect(at(50500).items.single.urgency, Urgency.dueSoon);
      expect(at(50999).items.single.urgency, Urgency.dueSoon);
      expect(at(51000).items.single.urgency, Urgency.overdue);
      expect(at(51000).items.single.milesLeft, 0);
    });

    test('due soon within 30 days, overdue the day after the due date', () {
      VehicleDue on(DateTime today) => computeVehicleDue(
            car(custom: [
              CustomReminderInput(
                  id: 9, serviceType: 'Inspection', dueDate: DateTime(2026, 6, 1)),
            ]),
            now: today,
          );
      expect(on(DateTime(2026, 5, 1)).items.single.urgency, Urgency.ok); // 31 days
      expect(on(DateTime(2026, 5, 2)).items.single.urgency, Urgency.dueSoon);
      expect(on(DateTime(2026, 6, 1, 23)).items.single.urgency, Urgency.dueSoon);
      expect(on(DateTime(2026, 6, 2)).items.single.urgency, Urgency.overdue);
    });

    test('an estimate can make it due soon, but never overdue', () {
      // 25 mi a day, 600 miles left: about 24 days, so due soon.
      final soon = computeVehicleDue(
        car(readings: readings, custom: [
          const CustomReminderInput(id: 1, serviceType: 'Oil', dueMileage: 48850),
        ]),
        now: now,
      );
      expect(soon.items.single.urgency, Urgency.dueSoon);

      // Weeks later with no new reading, the estimated date has passed, but
      // the typed mileage is still short of the due mileage.
      final later = computeVehicleDue(
        car(readings: readings, custom: [
          const CustomReminderInput(id: 1, serviceType: 'Oil', dueMileage: 48850),
        ]),
        now: DateTime(2026, 7, 15),
      );
      expect(later.items.single.estimatedDaysLeft, lessThan(0));
      expect(later.items.single.urgency, Urgency.dueSoon);
      expect(later.items.single.estimateStale, isTrue);
    });

    test('whichever comes first: the date can win over the miles', () {
      final due = computeVehicleDue(
        car(
          readings: readings,
          intervals: [oil],
          services: [
            ServiceInput(
                serviceType: 'Oil change',
                date: DateTime(2025, 11, 20),
                mileage: 47000),
          ],
        ),
        now: now,
      );
      final item = due.items.single;
      expect(item.dueDate, DateTime(2026, 5, 20));
      expect(item.urgency, Urgency.dueSoon); // 19 days
      expect(item.effectiveDate, DateTime(2026, 5, 20));
      expect(item.milesComeFirst, isFalse);
    });

    test('with no estimate, rows show miles unless only the date is close', () {
      DueItem item({required int current, required DateTime last}) =>
          computeVehicleDue(
            car(
              current: current,
              intervals: [oil],
              services: [
                ServiceInput(
                    serviceType: 'Oil change', date: last, mileage: 45000),
              ],
            ),
            now: now,
          ).items.single;

      // Both far: miles.
      expect(item(current: 46000, last: DateTime(2026, 4, 1)).milesComeFirst,
          isTrue);
      // Only the date close (Nov 20 plus 6 months is May 20): the date.
      expect(item(current: 46000, last: DateTime(2025, 11, 20)).milesComeFirst,
          isFalse);
      // Only the miles close: miles.
      expect(item(current: 49800, last: DateTime(2026, 4, 1)).milesComeFirst,
          isTrue);
      // Both close: whichever is closer on the 500 mi to 30 days scale.
      expect(item(current: 49900, last: DateTime(2025, 11, 20)).milesComeFirst,
          isTrue); // 100 mi against 19 days
      expect(item(current: 49600, last: DateTime(2025, 11, 10)).milesComeFirst,
          isFalse); // 400 mi against 9 days
    });

    test('months only intervals use time for the progress bar', () {
      final due = computeVehicleDue(
        car(
          intervals: [
            const IntervalInput(
                id: 3, serviceType: 'Wiper blades', intervalMonths: 12),
          ],
          services: [
            ServiceInput(
                serviceType: 'Wiper blades',
                date: DateTime(2025, 11, 1),
                mileage: 40000),
          ],
        ),
        now: now,
      );
      final item = due.items.single;
      expect(item.dueMileage, isNull);
      expect(item.dueDate, DateTime(2026, 11, 1));
      expect(item.progress, closeTo(181 / 365, 0.001));
    });

    test('disabled and empty intervals are skipped', () {
      final due = computeVehicleDue(
        car(intervals: [
          const IntervalInput(
              id: 1, serviceType: 'Oil change', intervalMiles: 5000, enabled: false),
          const IntervalInput(id: 2, serviceType: 'Nothing'),
        ]),
        now: now,
      );
      expect(due.items, isEmpty);
      expect(due.urgency, Urgency.ok);
      expect(due.mostUrgent, isNull);
    });

    test('items sort by urgency, then by how soon', () {
      final due = computeVehicleDue(
        car(current: 50000, custom: [
          CustomReminderInput(
              id: 1, serviceType: 'Far', dueDate: DateTime(2026, 12, 1)),
          const CustomReminderInput(id: 2, serviceType: 'Over', dueMileage: 49000),
          CustomReminderInput(
              id: 3, serviceType: 'Soon date', dueDate: DateTime(2026, 5, 20)),
          const CustomReminderInput(id: 4, serviceType: 'Soon miles', dueMileage: 50100),
        ]),
        now: now,
      );
      expect(due.items.map((i) => i.serviceType),
          ['Over', 'Soon miles', 'Soon date', 'Far']);
      expect(due.urgency, Urgency.overdue);
    });
  });

  test('previewing an interval change counts from the last service', () {
    final p = previewIntervalChange(
      lastDone: ServiceInput(
          serviceType: 'Oil change', date: DateTime(2026, 3, 12), mileage: 46000),
      oldMiles: 5000,
      oldMonths: 6,
      newMiles: 7000,
      newMonths: null,
    );
    expect(p.fromMileage, 51000);
    expect(p.toMileage, 53000);
    expect(p.fromDate, DateTime(2026, 9, 12));
    expect(p.toDate, isNull);
  });

  group('notification plan', () {
    VehicleNotifyInput input(VehicleDue due, {bool manual = true}) =>
        VehicleNotifyInput(name: 'Rogue', due: due, manualMileage: manual);

    test('a firm date gets a heads up a week before and one on the day', () {
      final now = DateTime(2026, 5, 1, 12);
      final due = computeVehicleDue(
        car(custom: [
          CustomReminderInput(
              id: 1, serviceType: 'Inspection', dueDate: DateTime(2026, 6, 15)),
        ]),
        now: now,
      );
      final plan = planNotifications(
          vehicles: [input(due)], now: now, nudgeEnabled: false);
      expect(plan.map((p) => p.at),
          [DateTime(2026, 6, 8, 9), DateTime(2026, 6, 15, 9)]);
      expect(plan.first.title, 'Inspection due in a week');
      expect(plan.last.title, 'Inspection due today');
      expect(plan.last.body, contains('Jun 15'));
      expect(plan.last.payload, 'vehicle:1');
    });

    test('a reminder for tomorrow gets one notification tomorrow at 9', () {
      // The Phase 4 "done when" check.
      final now = DateTime(2026, 5, 1, 20);
      final due = computeVehicleDue(
        car(custom: [
          CustomReminderInput(
              id: 1, serviceType: 'Test', dueDate: DateTime(2026, 5, 2)),
        ]),
        now: now,
      );
      final plan = planNotifications(
          vehicles: [input(due)], now: now, nudgeEnabled: false);
      expect(plan.map((p) => p.at), [DateTime(2026, 5, 2, 9)]);
    });

    test('nothing for today after 9, for overdue, or never logged items', () {
      final now = DateTime(2026, 5, 1, 9, 30);
      final due = computeVehicleDue(
        car(
          current: 52000,
          intervals: [
            const IntervalInput(id: 1, serviceType: 'Oil change', intervalMiles: 5000),
            const IntervalInput(id: 2, serviceType: 'Coolant', intervalMonths: 60),
          ],
          services: [
            ServiceInput(
                serviceType: 'Oil change',
                date: DateTime(2026, 1, 1),
                mileage: 46000),
          ],
          custom: [
            CustomReminderInput(
                id: 1, serviceType: 'Today', dueDate: DateTime(2026, 5, 1)),
            CustomReminderInput(
                id: 2, serviceType: 'Late', dueDate: DateTime(2026, 4, 1)),
          ],
        ),
        now: now,
      );
      expect(
        planNotifications(vehicles: [input(due)], now: now, nudgeEnabled: false),
        isEmpty,
      );
    });

    test('an estimate gets one heads up 10 days before, worded as an estimate',
        () {
      final now = DateTime(2026, 5, 1, 12);
      final due = computeVehicleDue(
        car(
          readings: [
            r(47500, DateTime(2026, 4, 1)),
            r(48250, DateTime(2026, 5, 1)),
          ],
          custom: [
            const CustomReminderInput(
                id: 1, serviceType: 'Oil change', dueMileage: 51000),
          ],
        ),
        now: now,
      );
      final plan = planNotifications(
          vehicles: [input(due)], now: now, nudgeEnabled: false);
      expect(plan.single.at, DateTime(2026, 8, 9, 9)); // Aug 19 less 10 days
      expect(plan.single.title, 'Oil change is probably due soon');
      expect(plan.single.body, contains('estimate'));
      expect(plan.single.body, contains('51,000 mi'));
    });

    test('an estimate less than 10 days away is announced on the day', () {
      final now = DateTime(2026, 5, 1, 12);
      final due = computeVehicleDue(
        car(
          readings: [
            r(47500, DateTime(2026, 4, 1)),
            r(48250, DateTime(2026, 5, 1)),
          ],
          custom: [
            const CustomReminderInput(
                id: 1, serviceType: 'Oil change', dueMileage: 48350),
          ],
        ),
        now: now,
      );
      final plan = planNotifications(
          vehicles: [input(due)], now: now, nudgeEnabled: false);
      expect(plan.single.at, DateTime(2026, 5, 5, 9)); // 100 mi at 25 a day
    });

    test('the mileage nudge comes 30 and 60 days after the newest reading', () {
      final now = DateTime(2026, 5, 1, 12);
      final due = computeVehicleDue(
        car(readings: [r(48250, DateTime(2026, 5, 1, 8))]),
        now: now,
      );
      final plan = planNotifications(
          vehicles: [input(due)], now: now, nudgeEnabled: true);
      expect(plan.map((p) => p.at),
          [DateTime(2026, 5, 31, 10), DateTime(2026, 6, 30, 10)]);
      expect(plan.first.title, 'Update your mileage?');
      expect(plan.first.body, contains('48,250 mi on May 1'));
      expect(plan.first.payload, 'updateMileage:1');

      // Off in Settings, or a Bluetooth car: no nudge.
      expect(
        planNotifications(vehicles: [input(due)], now: now, nudgeEnabled: false),
        isEmpty,
      );
      expect(
        planNotifications(
            vehicles: [input(due, manual: false)], now: now, nudgeEnabled: true),
        isEmpty,
      );
    });

    test('with an old reading, the nudge keeps a monthly rhythm from it', () {
      final now = DateTime(2026, 5, 1, 12);
      final due = computeVehicleDue(
        car(readings: [r(48250, DateTime(2026, 1, 1))]),
        now: now,
      );
      final plan = planNotifications(
          vehicles: [input(due)], now: now, nudgeEnabled: true);
      // Jan 1 plus 120 days is May 1 at 10:00, already past at noon, so the
      // next two are Jan 1 plus 150 and 180 days.
      expect(plan.map((p) => p.at),
          [DateTime(2026, 5, 31, 10), DateTime(2026, 6, 30, 10)]);
    });

    test('the plan is sorted and capped', () {
      final now = DateTime(2026, 1, 1);
      final reminders = [
        for (var i = 0; i < 300; i++)
          CustomReminderInput(
            id: i,
            serviceType: 'R$i',
            dueDate: DateTime(2026, 3, 1).add(Duration(days: 300 - i)),
          ),
      ];
      final due = computeVehicleDue(car(custom: reminders), now: now);
      final plan = planNotifications(
          vehicles: [input(due)], now: now, nudgeEnabled: false);
      expect(plan, hasLength(maxPlannedNotifications));
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i].at.isBefore(plan[i - 1].at), isFalse);
      }
    });
  });
  group('consistent readings', () {
    test('an old service logged later does not become the baseline', () {
      final typed = ReadingPoint(48250, DateTime(2026, 12, 1));
      final oldOil = ReadingPoint(45000, DateTime(2026, 12, 10));
      final out = consistentReadings([typed, oldOil], 48250);
      expect(out, [typed]);
    });

    test('a newer higher reading is still the baseline', () {
      final a = ReadingPoint(48250, DateTime(2026, 12, 1));
      final b = ReadingPoint(48900, DateTime(2026, 12, 10));
      expect(consistentReadings([a, b], 48900), [a, b]);
    });

    test('with no matching reading everything is kept', () {
      final a = ReadingPoint(48250, DateTime(2026, 12, 1));
      expect(consistentReadings([a], 50000), [a]);
    });
  });

  group('trip baseline', () {
    final typed = ReadingPoint(176994, DateTime(2026, 12, 1));

    test('a service at the typed mileage does not move it', () {
      final oil =
          ReadingPoint(176994, DateTime(2026, 12, 10), fromService: true);
      expect(tripBaseline([typed, oil]), typed);
    });

    test('a service with a higher mileage does', () {
      final oil =
          ReadingPoint(177100, DateTime(2026, 12, 10), fromService: true);
      expect(tripBaseline([oil, typed]), oil);
    });

    test('typing the same number again does', () {
      final again = ReadingPoint(176994, DateTime(2026, 12, 10));
      expect(tripBaseline([typed, again]), again);
    });
  });

  group('trip estimate (Phase 7)', () {
    final now = DateTime(2026, 12, 9, 12);
    // Typed 48,000 on Nov 9 and 48,750 on Dec 1 (22 days: about 34 mi a day).
    final readings = [r(48000, DateTime(2026, 11, 9)), r(48750, DateTime(2026, 12, 1))];
    const oil = IntervalInput(id: 1, serviceType: 'Oil change', intervalMiles: 5000);
    final lastOil = ServiceInput(serviceType: 'Oil change', date: DateTime(2026, 6, 1), mileage: 44000);

    DueItem oilItem({int? estimated, DateTime? at}) => computeVehicleDue(
          car(
            current: 48750,
            readings: readings,
            intervals: const [oil],
            services: [lastOil],
            estimated: estimated,
            estimatedAt: at,
          ),
          now: now,
        ).items.single;

    test('without trips nothing changes', () {
      final item = oilItem();
      expect(item.milesLeft, 250);
      expect(item.estimatedMilesLeft, isNull);
      expect(item.urgency, Urgency.dueSoon);
    });

    test('trips move Due soon and the date, never Overdue', () {
      final item = oilItem(estimated: 49020, at: DateTime(2026, 12, 8, 18));
      expect(item.milesLeft, 250, reason: 'the firm number is unchanged');
      expect(item.estimatedMilesLeft, -20);
      expect(item.urgency, Urgency.dueSoon, reason: 'an estimate never makes it overdue');
      expect(item.estimatedDate, isNull);
      expect(item.estimatedReachedOn, isNotNull);
      expect(item.progress, 1.0);
    });

    test('an estimate below the typed number is ignored', () {
      final item = oilItem(estimated: 48700, at: DateTime(2026, 12, 8));
      expect(item.estimatedMilesLeft, isNull);
      expect(item.milesLeft, 250);
    });

    test('an estimate older than the newest typed reading is ignored', () {
      final item = oilItem(estimated: 48900, at: DateTime(2026, 11, 30));
      expect(item.estimatedMilesLeft, isNull);
    });

    test('the estimated date counts from the estimate', () {
      // Far from due: interval 5,000 from 48,000 is 53,000.
      final last = ServiceInput(serviceType: 'Oil change', date: DateTime(2026, 11, 1), mileage: 48000);
      DueItem item(int? est) => computeVehicleDue(
            car(
              current: 48750,
              readings: readings,
              intervals: const [oil],
              services: [last],
              estimated: est,
              estimatedAt: est == null ? null : DateTime(2026, 12, 8),
            ),
            now: now,
          ).items.single;
      final typedOnly = item(null);
      final withTrips = item(49000);
      expect(withTrips.estimatedMilesLeft, 4000);
      expect(withTrips.estimatedDate!.isBefore(typedOnly.estimatedDate!), isTrue);
      expect(withTrips.urgency, Urgency.ok);
    });

    test('"probably due now" is notified once, at the next 9:00', () {
      final due = computeVehicleDue(
        car(
          current: 48750,
          readings: readings,
          intervals: const [oil],
          services: [lastOil],
          estimated: 49020,
          estimatedAt: DateTime(2026, 12, 9, 8),
        ),
        now: now,
      );
      final plan = planNotifications(
        vehicles: [VehicleNotifyInput(name: 'Rogue', due: due, manualMileage: false)],
        now: now,
        nudgeEnabled: true,
      );
      final notice = plan.where((n) => n.title == 'Oil change is probably due now').toList();
      expect(notice, hasLength(1));
      expect(notice.single.at, DateTime(2026, 12, 10, 9));
      expect(notice.single.body, contains('49,000 mi'));
    });

    test('the notice stops a couple of days after the crossing', () {
      final due = computeVehicleDue(
        car(
          current: 48750,
          readings: readings,
          intervals: const [oil],
          services: [lastOil],
          estimated: 49020,
          estimatedAt: DateTime(2026, 12, 2),
        ),
        now: now,
      );
      final plan = planNotifications(
        vehicles: [VehicleNotifyInput(name: 'Rogue', due: due, manualMileage: false)],
        now: now,
        nudgeEnabled: true,
      );
      expect(plan.where((n) => n.title.contains('probably due now')), isEmpty);
    });
  });
}
