import 'dart:convert';

import 'package:car_vitals/data/database.dart';
import 'package:car_vitals/services/epa_service.dart';
import 'package:car_vitals/services/lookups.dart';
import 'package:car_vitals/services/nhtsa_service.dart';
import 'package:car_vitals/services/recall_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A stand-in for NHTSA and the EPA, so no test touches the network. Set
/// what it should answer, then read [requests] to see what was asked.
class FakeWeb {
  /// Recalls the recalls service returns, as NHTSA writes them.
  List<Map<String, dynamic>> recalls = [];

  /// The vPIC "Results" row for any VIN. Null: an empty answer.
  Map<String, dynamic>? vinRow;

  /// EPA model menu: model name to a list of (id, text) options.
  Map<String, List<(String, String)>> epaOptions = {};

  /// EPA vehicle answers by id.
  Map<String, Map<String, dynamic>> epaVehicles = {};

  /// Any HTTP status other than 200 makes every answer fail.
  int status = 200;

  final List<Uri> requests = [];
  final List<Uri> opened = [];

  http.Client get client => MockClient((request) async {
        requests.add(request.url);
        if (status != 200) return http.Response('', status);
        final url = request.url;
        if (url.host == 'vpic.nhtsa.dot.gov') {
          return http.Response(
              jsonEncode({'Results': vinRow == null ? [] : [vinRow]}), 200);
        }
        if (url.path == '/recalls/recallsByVehicle') {
          return http.Response(jsonEncode({'results': recalls}), 200);
        }
        if (url.path.endsWith('/menu/model')) {
          return http.Response(
              jsonEncode({
                'menuItem': [
                  for (final m in epaOptions.keys) {'text': m, 'value': m},
                ],
              }),
              200);
        }
        if (url.path.endsWith('/menu/options')) {
          final options = epaOptions[url.queryParameters['model']] ?? const [];
          return http.Response(
              options.isEmpty
                  ? 'null'
                  : jsonEncode({
                      'menuItem': [
                        for (final o in options) {'text': o.$2, 'value': o.$1},
                      ],
                    }),
              200);
        }
        final id = url.pathSegments.last;
        final vehicle = epaVehicles[id];
        return http.Response(vehicle == null ? 'null' : jsonEncode(vehicle), 200);
      });

  Lookups lookupsFor(AppDatabase db, {DateTime Function()? clock}) => Lookups(
        nhtsa: NhtsaService(client: client),
        epa: EpaService(client: client),
        recalls: RecallService(db, NhtsaService(client: client), clock: clock),
        openUrl: (url) async {
          opened.add(url);
          return true;
        },
      );
}

/// A vPIC row for a public sample VIN, with the fields the app reads.
Map<String, dynamic> vinRowFor({
  String make = 'NISSAN',
  String model = 'Rogue',
  String year = '2016',
}) =>
    {
      'ErrorCode': '0',
      'ErrorText': '0 - VIN decoded clean.',
      'Make': make,
      'Model': model,
      'ModelYear': year,
      'DisplacementL': '2.5',
      'EngineCylinders': '4',
      'EngineHP': '170',
      'FuelTypePrimary': 'Gasoline',
      'TransmissionStyle': 'Continuously Variable Transmission (CVT)',
      'DriveType': 'AWD/All-Wheel Drive',
      'BodyClass': 'Sport Utility Vehicle (SUV)',
    };

Map<String, dynamic> recallRowFor(
  String number,
  String date, {
  String component = 'SEATS',
  bool parkIt = false,
}) =>
    {
      'Manufacturer': 'Maker',
      'NHTSACampaignNumber': number,
      'parkIt': parkIt,
      'ReportReceivedDate': date,
      'Component': component,
      'Summary': 'Summary of $number',
      'Consequence': 'Consequence of $number',
      'Remedy': 'Remedy for $number',
    };
