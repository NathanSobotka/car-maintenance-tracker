import 'dart:async';

import 'package:car_vitals/services/tracking.dart';

/// Stands in for the Kotlin tracking side.
class FakeTracking implements TrackingBridge {
  List<PairedDevice>? paired = const [
    PairedDevice('NissanConnect', 'AA:BB:CC:00:11:22'),
    PairedDevice('Galaxy Buds', 'AA:BB:CC:33:44:55'),
  ];
  List<TrackingLink> links = [];
  final List<Map<String, dynamic>> queue = [];
  ActiveTrip? active;
  bool mapsKey = false;
  final List<(int, String)> testStarts = [];
  int ends = 0;
  final _ready = StreamController<void>.broadcast();

  /// Queues a finished trip as the tracking side would.
  void addTrip(String id, int vehicleId, DateTime start, DateTime end, double meters, {bool test = false}) =>
      queue.add({
        'type': 'trip',
        'id': id,
        'vehicleId': vehicleId,
        'startedAt': start.millisecondsSinceEpoch,
        'endedAt': end.millisecondsSinceEpoch,
        'meters': meters,
        'isTest': test,
      });

  void addParking(String id, int vehicleId, double lat, double lon, double? accuracy, DateTime at) =>
      queue.add({
        'type': 'parking',
        'id': id,
        'vehicleId': vehicleId,
        'lat': lat,
        'lon': lon,
        'accuracy': accuracy,
        'at': at.millisecondsSinceEpoch,
      });

  /// Pretends the tracking side announced new events.
  void announce() => _ready.add(null);

  @override
  Stream<void> get eventsReady => _ready.stream;

  @override
  Future<List<PairedDevice>?> pairedDevices() async => paired;

  @override
  Future<void> setLinks(List<TrackingLink> value) async => links = value;

  @override
  Future<List<Map<String, dynamic>>> events() async => [...queue];

  @override
  Future<void> ack(List<String> ids) async => queue.removeWhere((e) => ids.contains(e['id']));

  @override
  Future<ActiveTrip?> activeTrip() async => active;

  @override
  Future<void> startTestTrip(int vehicleId, String name) async {
    testStarts.add((vehicleId, name));
    active = ActiveTrip(vehicleId: vehicleId, startedAt: DateTime.now(), miles: 0, isTest: true);
  }

  @override
  Future<void> endTrip() async {
    ends++;
    active = null;
  }

  @override
  Future<bool> hasMapsKey() async => mapsKey;

  ({double lat, double lon})? here;

  @override
  Future<({double lat, double lon})?> lastLocation() async => here;
}

class FakePermissions implements TrackingPermissions {
  final Map<TrackingNeed, bool> granted = {for (final n in TrackingNeed.values) n: false};
  final List<TrackingNeed> asked = [];

  @override
  Future<Map<TrackingNeed, bool>> status() async => {...granted};

  @override
  Future<bool> request(TrackingNeed need) async {
    asked.add(need);
    granted[need] = true;
    return true;
  }
}
