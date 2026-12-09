import 'dart:convert';

import 'package:car_vitals/logic/spec_fields.dart';
import 'package:car_vitals/services/epa_service.dart';
import 'package:car_vitals/services/nhtsa_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A vPIC row as the service sent it for a public sample VIN, with only the
/// fields the app reads.
Map<String, dynamic> vinAnswer({String errorCode = '0', String errorText = '0 - VIN decoded clean.'}) => {
      'Count': 1,
      'Results': [
        {
          'ErrorCode': errorCode,
          'ErrorText': errorText,
          'Make': 'HONDA',
          'Model': 'Accord',
          'ModelYear': '2003',
          'Trim': 'EX-V6',
          'DisplacementL': '2.998832712',
          'EngineCylinders': '6',
          'EngineHP': '240',
          'FuelTypePrimary': 'Gasoline',
          'TransmissionStyle': 'Automatic',
          'TransmissionSpeeds': '5',
          'DriveType': '',
          'BodyClass': 'Coupe',
          'GVWR': '',
          'Doors': 'Not Applicable',
        }
      ],
    };

Map<String, dynamic> recallRow(String number, String date, {bool parkIt = false}) => {
      'Manufacturer': 'Nissan North America, Inc.',
      'NHTSACampaignNumber': number,
      'parkIt': parkIt,
      'ReportReceivedDate': date,
      'Component': 'SEATS',
      'Summary': 'Summary for $number',
      'Consequence': 'Risk for $number',
      'Remedy': 'Fix for $number',
    };

http.Client replying(String body, {int status = 200, void Function(Uri)? onRequest}) =>
    MockClient((request) async {
      onRequest?.call(request.url);
      return http.Response(body, status);
    });

void main() {
  group('VIN decode', () {
    test('keeps what the service returned and leaves blanks out', () {
      final decode = parseVinDecode(vinAnswer());
      expect(decode.values, {
        SpecField.engineSize: '3.0 L',
        SpecField.cylinders: '6',
        SpecField.enginePower: '240 hp',
        SpecField.fuelType: 'Gasoline',
        SpecField.transmission: 'Automatic, 5 speed',
        SpecField.bodyClass: 'Coupe',
      });
      // The blank drive and weight are not invented.
      expect(decode.values.containsKey(SpecField.driveType), isFalse);
      expect(decode.values.containsKey(SpecField.weightRating), isFalse);
      expect([decode.year, decode.make, decode.model, decode.trim],
          [2003, 'HONDA', 'Accord', 'EX-V6']);
      expect(decode.problem, isNull);
    });

    test('passes on the decoder\'s complaint about a bad VIN', () {
      final decode = parseVinDecode(vinAnswer(errorCode: '6', errorText: '6 - Incomplete VIN'));
      expect(decode.problem, '6 - Incomplete VIN');
    });

    test('an empty answer gives no values', () {
      final decode = parseVinDecode({'Results': []});
      expect(decode.values, isEmpty);
      expect(decode.make, isNull);
    });

    test('checks the shape of a VIN before asking', () async {
      expect(NhtsaService.looksLikeVin('1HGCM82633A004352'), isTrue);
      expect(NhtsaService.looksLikeVin('1hgcm82633a004352'), isTrue);
      expect(NhtsaService.looksLikeVin('1HGCM82633A00435'), isFalse); // 16
      expect(NhtsaService.looksLikeVin('1HGCM82633A00435I'), isFalse); // has an I
      var asked = false;
      final service = NhtsaService(client: replying('{}', onRequest: (_) => asked = true));
      await expectLater(service.decodeVin('too short'), throwsA(isA<LookupException>()));
      expect(asked, isFalse);
    });

    test('asks vPIC for the VIN and parses the answer', () async {
      late Uri asked;
      final service = NhtsaService(
        client: replying(jsonEncode(vinAnswer()), onRequest: (u) => asked = u),
      );
      final decode = await service.decodeVin(' 1hgcm82633a004352 ');
      expect(asked.host, 'vpic.nhtsa.dot.gov');
      expect(asked.path, '/api/vehicles/DecodeVinValues/1HGCM82633A004352');
      expect(decode.values[SpecField.cylinders], '6');
    });
  });

  group('Recalls', () {
    test('NHTSA writes dates day first', () {
      expect(parseNhtsaDate('14/11/2017'), DateTime(2017, 11, 14));
      expect(parseNhtsaDate('06/03/2019'), DateTime(2019, 3, 6));
      expect(parseNhtsaDate('2017-11-14'), isNull);
      expect(parseNhtsaDate('31/13/2017'), isNull);
      expect(parseNhtsaDate(null), isNull);
    });

    test('lists newest first, once per campaign', () {
      final recalls = parseRecalls({
        'results': [
          recallRow('16V244000', '26/04/2016'),
          recallRow('23V093000', '16/02/2023', parkIt: true),
          recallRow('16V244000', '26/04/2016'), // a repeat
          recallRow('', '01/01/2020'), // no number: skipped
        ],
      });
      expect(recalls.map((r) => r.campaignNumber), ['23V093000', '16V244000']);
      expect(recalls.first.parkIt, isTrue);
      expect(recalls.last.consequence, 'Risk for 16V244000');
    });

    test('no results is an empty list', () {
      expect(parseRecalls({'Count': 0, 'results': []}), isEmpty);
      expect(parseRecalls({'Message': 'nope'}), isEmpty);
    });

    test('asks by make, model and year', () async {
      late Uri asked;
      final service = NhtsaService(
        client: replying(jsonEncode({'results': [recallRow('17V716000', '14/11/2017')]}),
            onRequest: (u) => asked = u),
      );
      final recalls = await service.recallsFor(make: 'Nissan', model: 'Rogue', year: 2016);
      expect(asked.host, 'api.nhtsa.gov');
      expect(asked.path, '/recalls/recallsByVehicle');
      expect(asked.queryParameters, {'make': 'Nissan', 'model': 'Rogue', 'modelYear': '2016'});
      expect(recalls.single.reportDate, DateTime(2017, 11, 14));
    });

    test('says what went wrong, offline or refused', () async {
      Future<void> expectMessage(http.Client client, Matcher message) => expectLater(
            NhtsaService(client: client).recallsFor(make: 'a', model: 'b', year: 2016),
            throwsA(isA<LookupException>().having((e) => e.message, 'message', message)),
          );
      await expectMessage(replying('', status: 403), contains('403'));
      await expectMessage(replying('<html>'), contains('unexpected'));
      await expectMessage(
        MockClient((_) async => throw http.ClientException('no route')),
        contains('internet'),
      );
    });

    test('times out instead of hanging', () async {
      final service = NhtsaService(
        client: MockClient((_) => Future.delayed(const Duration(seconds: 5), () => http.Response('{}', 200))),
        timeout: const Duration(milliseconds: 50),
      );
      await expectLater(
        service.recallsFor(make: 'a', model: 'b', year: 2016),
        throwsA(isA<LookupException>().having((e) => e.message, 'message', contains('too long'))),
      );
    });

    test('links to the NHTSA page that answers for one VIN', () {
      final url = NhtsaService.vinRecallPage(' 1hgcm82633a004352 ');
      expect(url.toString(), 'https://www.nhtsa.gov/recalls?vin=1HGCM82633A004352');
    });
  });

  group('EPA', () {
    test('a menu with one item is an object, with several a list, empty is null', () {
      expect(parseMenu({'menuItem': {'text': 'A', 'value': '1'}}).map((i) => i.value), ['1']);
      expect(parseMenu({'menuItem': [{'text': 'A', 'value': '1'}, {'text': 'B', 'value': '2'}]}).length, 2);
      expect(parseMenu(null), isEmpty);
      expect(parseMenu({'menuItem': null}), isEmpty);
    });

    // The shape fueleconomy.gov sent for the 2016 Rogue AWD (id 36941).
    final rogue = {
      'city08': '25', 'highway08': '31', 'comb08': '27', 'cylinders': '4', 'displ': '2.5',
      'drive': 'All-Wheel Drive', 'fuelType': 'Regular', 'trany': 'Automatic (variable gear ratios)',
    };

    test('turns an EPA vehicle into specs', () {
      expect(parseEpaVehicle(rogue).values, {
        SpecField.mpgCity: '25 mpg',
        SpecField.mpgHighway: '31 mpg',
        SpecField.mpgCombined: '27 mpg',
        SpecField.cylinders: '4',
        SpecField.engineSize: '2.5 L',
        SpecField.driveType: 'All-Wheel Drive',
        SpecField.fuelType: 'Regular',
        SpecField.transmission: 'Automatic (variable gear ratios)',
      });
    });

    test('an electric car reports mpge and has no engine', () {
      final ev = parseEpaVehicle({
        'city08': '85', 'highway08': '82', 'comb08': '84', 'cylinders': '', 'displ': '',
        'drive': 'Front-Wheel Drive', 'fuelType': 'Electricity',
      });
      expect(ev.values[SpecField.mpgCombined], '84 mpge');
      expect(ev.values.containsKey(SpecField.engineSize), isFalse);
      expect(ev.values.containsKey(SpecField.cylinders), isFalse);
    });

    test('finds every EPA model for the car and lets the user choose', () async {
      final asked = <Uri>[];
      final client = MockClient((request) async {
        asked.add(request.url);
        final path = request.url.path;
        if (path.endsWith('/menu/model')) {
          return http.Response(
              jsonEncode({'menuItem': [
                {'text': 'Murano AWD', 'value': 'Murano AWD'},
                {'text': 'Rogue AWD', 'value': 'Rogue AWD'},
                {'text': 'Rogue FWD', 'value': 'Rogue FWD'},
                {'text': 'Rogue Select', 'value': 'Rogue Select'},
                {'text': 'Rogueish', 'value': 'Rogueish'}, // not this model
              ]}),
              200);
        }
        if (path.endsWith('/menu/options')) {
          final model = request.url.queryParameters['model'];
          return http.Response(
              model == 'Rogue AWD'
                  ? jsonEncode({'menuItem': {'text': 'Auto (variable gear ratios), 4 cyl, 2.5 L', 'value': '36941'}})
                  : 'null',
              200);
        }
        return http.Response('{}', 404);
      });
      final options = await EpaService(client: client)
          .optionsFor(year: 2016, make: 'Nissan', model: 'Rogue');
      expect(options.map((o) => '${o.id}|${o.label}'),
          ['36941|Rogue AWD, Auto (variable gear ratios), 4 cyl, 2.5 L']);
      // Murano and Rogueish were never asked about.
      expect(asked.any((u) => u.queryParameters['model'] == 'Murano AWD'), isFalse);
      expect(asked.any((u) => u.queryParameters['model'] == 'Rogueish'), isFalse);
    });

    test('says so when the EPA does not list the car', () async {
      final client = replying('null');
      expect(
        await EpaService(client: client).optionsFor(year: 1999, make: 'Nissan', model: 'Rogue'),
        isEmpty,
      );
    });

    test('a refused request is reported', () async {
      await expectLater(
        EpaService(client: replying('', status: 500)).vehicle('1'),
        throwsA(isA<LookupException>()),
      );
    });
  });

  test('every spec a service can fill has a spec group and a hint', () {
    for (final f in SpecField.values) {
      expect(f.label, isNotEmpty);
      expect(f.hint, isNotEmpty);
    }
    // Maintenance specs have no reliable free source: they are typed in.
    for (final f in [SpecField.oilType, SpecField.tireSize, SpecField.wiperSizes, SpecField.batterySize]) {
      expect(f.lookup, isFalse);
    }
  });
}
