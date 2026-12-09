import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../logic/spec_fields.dart';
import 'nhtsa_service.dart' show LookupException;

/// One way a model was sold, as the EPA lists it. The user picks the right one,
/// because "Rogue AWD" has more than one engine and transmission over the years.
class EpaOption {
  const EpaOption({required this.id, required this.model, required this.text});

  final String id;

  /// The EPA's model name, for example "Rogue AWD".
  final String model;

  /// For example "Auto (variable gear ratios), 4 cyl, 2.5 L".
  final String text;

  String get label => '$model, $text';
}

/// Fuel economy and drivetrain facts for one EPA vehicle.
class EpaVehicle {
  const EpaVehicle({required this.values});

  final Map<SpecField, String> values;
}

/// The EPA's fueleconomy.gov web service. Free, no key. No terms or rate limit
/// were found published, so the app asks only when the user does, and each
/// question is small.
class EpaService {
  EpaService({http.Client? client, this.timeout = const Duration(seconds: 20)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static const _host = 'www.fueleconomy.gov';

  Future<dynamic> _get(String path, [Map<String, String>? query]) async {
    try {
      final response = await _client
          .get(Uri.https(_host, path, query),
              headers: const {'Accept': 'application/json', 'User-Agent': 'CarVitals'})
          .timeout(timeout);
      if (response.statusCode != 200) {
        throw LookupException('fueleconomy.gov answered ${response.statusCode}. Try again later.');
      }
      final body = response.body.trim();
      // An empty menu comes back as "null" or an empty body.
      if (body.isEmpty || body == 'null' || !body.startsWith('{')) return null;
      return jsonDecode(body);
    } on TimeoutException {
      throw const LookupException('fueleconomy.gov took too long to answer.');
    } on FormatException {
      throw const LookupException('fueleconomy.gov sent something unexpected.');
    } on http.ClientException {
      throw const LookupException('Could not reach fueleconomy.gov. Check the internet connection.');
    }
  }

  /// Every EPA model name for a year and make.
  Future<List<String>> models(int year, String make) async =>
      parseMenu(await _get('/ws/rest/vehicle/menu/model', {'year': '$year', 'make': make}))
          .map((i) => i.value)
          .toList();

  /// The ways this car was sold, across every EPA model name that starts with
  /// the car's model ("Rogue" finds "Rogue AWD" and "Rogue FWD"). Nothing is
  /// chosen for the user.
  Future<List<EpaOption>> optionsFor({
    required int year,
    required String make,
    required String model,
  }) async {
    final names = await models(year, make);
    final wanted = model.trim().toLowerCase();
    final matching = names.where((n) {
      final lower = n.toLowerCase();
      return lower == wanted || lower.startsWith('$wanted ');
    }).toList();
    final options = <EpaOption>[];
    for (final name in matching) {
      final menu = await _get('/ws/rest/vehicle/menu/options', {
        'year': '$year',
        'make': make,
        'model': name,
      });
      for (final item in parseMenu(menu)) {
        options.add(EpaOption(id: item.value, model: name, text: item.text));
      }
    }
    return options;
  }

  Future<EpaVehicle> vehicle(String id) async {
    final json = await _get('/ws/rest/vehicle/$id');
    if (json is! Map<String, dynamic>) {
      throw const LookupException('fueleconomy.gov has no details for that one.');
    }
    return parseEpaVehicle(json);
  }
}

class MenuItem {
  const MenuItem(this.text, this.value);

  final String text;
  final String value;
}

/// The menu answer holds one item as an object and several as a list.
List<MenuItem> parseMenu(dynamic json) {
  if (json is! Map) return const [];
  final items = json['menuItem'];
  final list = items is List ? items : (items == null ? const [] : [items]);
  return [
    for (final i in list)
      if (i is Map && i['value'] != null)
        MenuItem(i['text']?.toString() ?? '', i['value'].toString()),
  ];
}

String? _text(Object? v) {
  final t = v?.toString().trim();
  if (t == null || t.isEmpty || t == '0' || t == '0.0') return null;
  return t;
}

String? _mpg(Object? v) {
  final t = _text(v);
  return t == null ? null : '$t mpg';
}

/// Public so tests can feed it a saved answer. Electric cars report "mpge".
EpaVehicle parseEpaVehicle(Map<String, dynamic> json) {
  final electric = json['fuelType']?.toString() == 'Electricity';
  final values = <SpecField, String>{};
  void put(SpecField field, String? value) {
    if (value != null) values[field] = value;
  }

  String? mpg(Object? v) {
    final t = _mpg(v);
    return t == null ? null : (electric ? t.replaceFirst('mpg', 'mpge') : t);
  }

  put(SpecField.mpgCity, mpg(json['city08']));
  put(SpecField.mpgHighway, mpg(json['highway08']));
  put(SpecField.mpgCombined, mpg(json['comb08']));
  put(SpecField.driveType, _text(json['drive']));
  put(SpecField.fuelType, _text(json['fuelType']));
  put(SpecField.cylinders, _text(json['cylinders']));
  final displ = _text(json['displ']);
  put(SpecField.engineSize, displ == null ? null : '$displ L');
  put(SpecField.transmission, _text(json['trany']));
  return EpaVehicle(values: values);
}
