import 'dart:io';

import 'package:car_vitals/data/export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final rogue = ExportCar(
    name: 'Rogue',
    vin: 'TESTVIN123',
    mileage: 105000,
    records: [
      ExportRecord(date: DateTime(2026, 1, 5), service: 'Tire rotation', mileage: 99000),
      ExportRecord(date: DateTime(2026, 11, 1), service: 'Oil change', mileage: 104000, cost: 59.9, notes: '=SUM(A1), "full synthetic"', photos: 1),
    ],
  );

  test('the CSV has a header and one row per service, newest first', () {
    final lines = buildCsv([rogue]).trim().split(RegExp(r'\r?\n'));
    expect(lines.first, 'Car,VIN,Date,Service,Mileage,Cost,Notes,Photos');
    expect(lines, hasLength(3));
    expect(lines[1], startsWith('Rogue,TESTVIN123,2026-11-01,Oil change,104000,59.90,'));
    // Quoted, and not left as a live formula.
    expect(lines[1], contains('"\'=SUM(A1), ""full synthetic""",1'));
    expect(lines[2], 'Rogue,TESTVIN123,2026-01-05,Tire rotation,99000,,,0');
  });

  test('the PDF builds, including a long history and a car with none', () async {
    final font = File('assets/fonts/Inter.ttf').readAsBytesSync().buffer.asByteData();
    final long = ExportCar(name: 'Mazda', mileage: 40000, records: [
      for (var i = 0; i < 500; i++)
        ExportRecord(date: DateTime(2020).add(Duration(days: i)), service: 'Oil change', mileage: 1000 + i, cost: 40, notes: 'note ~ $i'),
    ]);
    final bytes = await buildPdf(
      [rogue, long, const ExportCar(name: 'New', mileage: 0, records: [])],
      fontBytes: font,
      made: DateTime(2026, 12, 10),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(10000));
  });
}
