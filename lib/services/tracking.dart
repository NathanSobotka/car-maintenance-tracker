import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';

import '../data/database.dart';
import '../logic/trip_math.dart';

/// A paired Bluetooth device, as Android lists it.
class PairedDevice {
  const PairedDevice(this.name, this.address);

  final String name;
  final String address;
}

/// A car the tracking side should watch for.
class TrackingLink {
  const TrackingLink({required this.address, required this.vehicleId, required this.name});

  final String address;
  final int vehicleId;
  final String name;

  Map<String, Object> toMap() => {'address': address, 'vehicleId': vehicleId, 'name': name};
}

/// A drive being measured right now.
class ActiveTrip {
  const ActiveTrip({
    required this.vehicleId,
    required this.startedAt,
    required this.miles,
    required this.isTest,
  });

  final int vehicleId;
  final DateTime startedAt;

  /// Raw GPS miles so far (saved every 15 seconds).
  final double miles;
  final bool isTest;
}

/// The Kotlin tracking side (DESIGN.md, Phase 7 build design). An interface
/// so tests can use a fake.
abstract class TrackingBridge {
  /// Paired devices, or null when the Nearby devices permission is missing.
  Future<List<PairedDevice>?> pairedDevices();

  Future<void> setLinks(List<TrackingLink> links);

  /// Finished trips and parking spots waiting to be saved, as JSON maps.
  Future<List<Map<String, dynamic>>> events();

  Future<void> ack(List<String> ids);

  Future<ActiveTrip?> activeTrip();

  Future<void> startTestTrip(int vehicleId, String name);

  Future<void> endTrip();

  Future<bool> hasMapsKey();

  /// The phone's last known position, or null (no permission or no fix).
  Future<({double lat, double lon})?> lastLocation();

  /// Fires when the tracking side has queued something new.
  Stream<void> get eventsReady;
}

class ChannelTrackingBridge implements TrackingBridge {
  ChannelTrackingBridge() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'eventsReady') _ready.add(null);
    });
  }

  static const _channel = MethodChannel('car_vitals/tracking');
  final _ready = StreamController<void>.broadcast();

  @override
  Stream<void> get eventsReady => _ready.stream;

  @override
  Future<List<PairedDevice>?> pairedDevices() async {
    final list = await _channel.invokeListMethod<Map<Object?, Object?>>('pairedDevices');
    if (list == null) return null;
    return [for (final d in list) PairedDevice('${d['name']}', '${d['address']}')];
  }

  @override
  Future<void> setLinks(List<TrackingLink> links) =>
      _channel.invokeMethod('setLinks', {'links': [for (final l in links) l.toMap()]});

  @override
  Future<List<Map<String, dynamic>>> events() async {
    final text = await _channel.invokeMethod<String>('events') ?? '[]';
    final list = jsonDecode(text) as List;
    return [for (final e in list) (e as Map).cast<String, dynamic>()];
  }

  @override
  Future<void> ack(List<String> ids) => _channel.invokeMethod('ack', {'ids': ids});

  @override
  Future<ActiveTrip?> activeTrip() async {
    final m = await _channel.invokeMapMethod<String, Object?>('activeTrip');
    if (m == null) return null;
    return ActiveTrip(
      vehicleId: (m['vehicleId'] as num).toInt(),
      startedAt: DateTime.fromMillisecondsSinceEpoch((m['startedAt'] as num).toInt()),
      miles: (m['meters'] as num).toDouble() / metersPerMile,
      isTest: m['isTest'] == true,
    );
  }

  @override
  Future<void> startTestTrip(int vehicleId, String name) =>
      _channel.invokeMethod('startTestTrip', {'vehicleId': vehicleId, 'name': name});

  @override
  Future<void> endTrip() => _channel.invokeMethod('endTrip');

  @override
  Future<bool> hasMapsKey() async => await _channel.invokeMethod<bool>('hasMapsKey') ?? false;

  @override
  Future<({double lat, double lon})?> lastLocation() async {
    final m = await _channel.invokeMapMethod<String, Object?>('lastLocation');
    if (m == null) return null;
    return (lat: (m['lat'] as num).toDouble(), lon: (m['lon'] as num).toDouble());
  }
}

/// Copies finished trips and parking spots from the tracking side into the
/// database, then tells it to forget them. Safe to run again at any time:
/// each event has a unique id, so nothing is counted twice.
Future<int> importTrackingEvents(AppDatabase db, TrackingBridge bridge) async {
  final events = await bridge.events();
  if (events.isEmpty) return 0;
  final trips = <TripsCompanion>[];
  final parking = <ParkedLocationsCompanion>[];
  final ids = <String>[];
  for (final e in events) {
    final id = e['id'];
    final vehicleId = e['vehicleId'];
    if (id is! String || vehicleId is! num) continue;
    ids.add(id);
    DateTime at(Object? ms) => DateTime.fromMillisecondsSinceEpoch((ms as num).toInt());
    try {
      if (e['type'] == 'trip') {
        trips.add(TripsCompanion.insert(
          vehicleId: vehicleId.toInt(),
          eventId: id,
          startedAt: at(e['startedAt']),
          endedAt: at(e['endedAt']),
          rawMiles: (e['meters'] as num).toDouble() / metersPerMile,
          isTest: Value(e['isTest'] == true),
        ));
      } else if (e['type'] == 'parking') {
        final accuracy = e['accuracy'];
        parking.add(ParkedLocationsCompanion.insert(
          vehicleId: vehicleId.toInt(),
          eventId: id,
          latitude: (e['lat'] as num).toDouble(),
          longitude: (e['lon'] as num).toDouble(),
          accuracyMeters: Value(accuracy is num ? accuracy.toDouble() : null),
          parkedAt: at(e['at']),
        ));
      }
    } catch (_) {
      // A damaged event is dropped (and acknowledged) rather than blocking
      // every later one.
    }
  }
  await db.importTracking(newTrips: trips, newParking: parking);
  await bridge.ack(ids);
  return trips.length + parking.length;
}

/// The permissions and settings trip tracking needs (DESIGN.md, Phase 7).
enum TrackingNeed {
  /// Nearby devices (Bluetooth connect), Android 12 and newer.
  bluetooth,

  /// Location "Allow all the time".
  locationAlways,

  /// Battery "Unrestricted" (battery optimization off), so Android lets the
  /// tracking start from the background.
  battery,

  /// Notifications, for the ongoing "Tracking a drive" note.
  notifications,
}

/// Checks and asks for each [TrackingNeed]. An interface so tests can fake it.
abstract class TrackingPermissions {
  Future<Map<TrackingNeed, bool>> status();

  /// Asks for one. Returns whether it is now granted.
  Future<bool> request(TrackingNeed need);
}
