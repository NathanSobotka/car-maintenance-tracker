import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../logic/spec_fields.dart';

/// A lookup that could not finish: offline, a timeout, or the service said no.
class LookupException implements Exception {
  const LookupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// What the VIN decoder says about a car. [values] holds only what the service
/// actually returned. A blank answer is left out, never filled in.
class VinDecode {
  const VinDecode({
    required this.values,
    required this.year,
    required this.make,
    required this.model,
    required this.trim,
    required this.problem,
  });

  final Map<SpecField, String> values;

  /// What the VIN itself says the car is, so a typo or the wrong VIN shows.
  final int? year;
  final String? make;
  final String? model;
  final String? trim;

  /// The decoder's own complaint (a bad check digit, an unknown VIN), or null.
  final String? problem;
}

/// One safety recall from NHTSA.
class RecallInfo {
  const RecallInfo({
    required this.campaignNumber,
    required this.component,
    required this.summary,
    required this.consequence,
    required this.remedy,
    required this.reportDate,
    required this.manufacturer,
    required this.parkIt,
  });

  final String campaignNumber;
  final String component;
  final String summary;
  final String consequence;
  final String remedy;
  final DateTime? reportDate;
  final String manufacturer;

  /// The maker says: do not drive it until it is fixed.
  final bool parkIt;
}

/// NHTSA's two free services: the vPIC VIN decoder and the recalls list.
///
/// Both need no key. NHTSA's vPIC FAQ says there is no daily limit, while its
/// About page mentions quotas and automatic throttling, so the app only asks
/// when the user does or once a day per car. The recalls service has no VIN
/// lookup (it answers 403), so recalls are by make, model and year.
class NhtsaService {
  NhtsaService({http.Client? client, this.timeout = const Duration(seconds: 20)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static const _vpic = 'vpic.nhtsa.dot.gov';
  static const _api = 'api.nhtsa.gov';

  /// A VIN is 17 letters and digits, never I, O or Q.
  static bool looksLikeVin(String vin) =>
      RegExp(r'^[A-HJ-NPR-Z0-9]{17}$').hasMatch(vin.toUpperCase());

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json', 'User-Agent': 'CarVitals'})
          .timeout(timeout);
      if (response.statusCode != 200) {
        throw LookupException('NHTSA answered ${response.statusCode}. Try again later.');
      }
      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic>) {
        throw const LookupException('NHTSA sent something unexpected.');
      }
      return body;
    } on TimeoutException {
      throw const LookupException('NHTSA took too long to answer.');
    } on FormatException {
      throw const LookupException('NHTSA sent something unexpected.');
    } on http.ClientException {
      throw const LookupException('Could not reach NHTSA. Check the internet connection.');
    }
  }

  Future<VinDecode> decodeVin(String vin) async {
    final clean = vin.trim().toUpperCase();
    if (!looksLikeVin(clean)) {
      throw const LookupException('A VIN is 17 letters and digits, without I, O or Q.');
    }
    final json = await _getJson(
      Uri.https(_vpic, '/api/vehicles/DecodeVinValues/$clean', {'format': 'json'}),
    );
    return parseVinDecode(json);
  }

  /// Recalls that exist for this kind of car. They do not say whether this
  /// particular car was already repaired.
  Future<List<RecallInfo>> recallsFor({
    required String make,
    required String model,
    required int year,
  }) async {
    final json = await _getJson(
      Uri.https(_api, '/recalls/recallsByVehicle', {
        'make': make,
        'model': model,
        'modelYear': '$year',
      }),
    );
    return parseRecalls(json);
  }

  /// The NHTSA page where anyone can look up open recalls for one VIN. The
  /// answer there is about that exact car, which the API cannot give.
  static Uri vinRecallPage(String vin) =>
      Uri.https('www.nhtsa.gov', '/recalls', {'vin': vin.trim().toUpperCase()});
}

String? _clean(Object? value) {
  final text = value?.toString().trim();
  if (text == null || text.isEmpty) return null;
  if (text == 'Not Applicable' || text == '0') return null;
  return text;
}

String _trimNumber(String text) {
  final n = double.tryParse(text);
  if (n == null) return text;
  return n == n.roundToDouble() ? '${n.round()}' : n.toStringAsFixed(1);
}

/// Turns a vPIC "DecodeVinValues" answer into specs. Public so tests can feed
/// it a saved answer.
VinDecode parseVinDecode(Map<String, dynamic> json) {
  final results = json['Results'];
  final row = results is List && results.isNotEmpty && results.first is Map
      ? (results.first as Map).cast<String, dynamic>()
      : const <String, dynamic>{};

  final values = <SpecField, String>{};
  void put(SpecField field, String? value) {
    if (value != null) values[field] = value;
  }

  final displacement = _clean(row['DisplacementL']);
  put(SpecField.engineSize,
      displacement == null ? null : '${double.tryParse(displacement)?.toStringAsFixed(1) ?? displacement} L');
  put(SpecField.cylinders, _clean(row['EngineCylinders']));
  final hp = _clean(row['EngineHP']);
  put(SpecField.enginePower, hp == null ? null : '${_trimNumber(hp)} hp');
  put(SpecField.fuelType, _clean(row['FuelTypePrimary']));

  final style = _clean(row['TransmissionStyle']);
  final speeds = _clean(row['TransmissionSpeeds']);
  put(SpecField.transmission,
      style == null ? null : (speeds == null ? style : '$style, $speeds speed'));
  put(SpecField.driveType, _clean(row['DriveType']));
  put(SpecField.bodyClass, _clean(row['BodyClass']));
  put(SpecField.weightRating, _clean(row['GVWR']));

  final errorCode = _clean(row['ErrorCode']);
  final errorText = _clean(row['ErrorText']);
  // "0" means no error. Codes such as "1" (check digit) or "6" (incomplete
  // VIN) come with text worth showing.
  final problem = (errorCode == null || errorText == null) ? null : errorText;

  return VinDecode(
    values: values,
    year: int.tryParse(_clean(row['ModelYear']) ?? ''),
    make: _clean(row['Make']),
    model: _clean(row['Model']),
    trim: _clean(row['Trim']),
    problem: problem,
  );
}

/// NHTSA writes dates as day/month/year ("14/11/2017").
DateTime? parseNhtsaDate(String? text) {
  if (text == null) return null;
  final m = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(text.trim());
  if (m == null) return null;
  final day = int.parse(m[1]!), month = int.parse(m[2]!), year = int.parse(m[3]!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  return DateTime(year, month, day);
}

List<RecallInfo> parseRecalls(Map<String, dynamic> json) {
  final results = json['results'];
  if (results is! List) return const [];
  final seen = <String>{};
  final recalls = <RecallInfo>[];
  for (final r in results) {
    if (r is! Map) continue;
    final number = r['NHTSACampaignNumber']?.toString().trim() ?? '';
    // One campaign can appear twice. Keep the first.
    if (number.isEmpty || !seen.add(number)) continue;
    recalls.add(RecallInfo(
      campaignNumber: number,
      component: r['Component']?.toString().trim() ?? '',
      summary: r['Summary']?.toString().trim() ?? '',
      consequence: r['Consequence']?.toString().trim() ?? '',
      remedy: r['Remedy']?.toString().trim() ?? '',
      reportDate: parseNhtsaDate(r['ReportReceivedDate']?.toString()),
      manufacturer: r['Manufacturer']?.toString().trim() ?? '',
      parkIt: r['parkIt'] == true,
    ));
  }
  // Newest first.
  recalls.sort((a, b) => (b.reportDate ?? DateTime(0)).compareTo(a.reportDate ?? DateTime(0)));
  return recalls;
}
