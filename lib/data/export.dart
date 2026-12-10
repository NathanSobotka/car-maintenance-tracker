import 'dart:isolate';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// One car's history, as plain values so it can cross to another isolate.
class ExportCar {
  const ExportCar({
    required this.name,
    required this.mileage,
    required this.records,
    this.vin,
  });

  final String name;
  final int mileage;
  final String? vin;
  final List<ExportRecord> records;
}

class ExportRecord {
  const ExportRecord({
    required this.date,
    required this.service,
    required this.mileage,
    this.cost,
    this.notes,
    this.photos = 0,
  });

  final DateTime date;
  final String service;
  final int mileage;
  final double? cost;
  final String? notes;
  final int photos;
}

List<ExportRecord> _newestFirst(List<ExportRecord> records) =>
    [...records]..sort((a, b) => b.date.compareTo(a.date));

/// Stops a spreadsheet from running a typed note as a formula.
String _cell(String text) =>
    text.startsWith(RegExp(r'[=+\-@]')) ? "'$text" : text;

/// A spreadsheet of every service, one row each, newest first per car.
String buildCsv(List<ExportCar> cars) => Csv().encode([
      ['Car', 'VIN', 'Date', 'Service', 'Mileage', 'Cost', 'Notes', 'Photos'],
      for (final car in cars)
        for (final r in _newestFirst(car.records))
          [
            _cell(car.name),
            car.vin ?? '',
            DateFormat('yyyy-MM-dd').format(r.date),
            _cell(r.service),
            r.mileage,
            r.cost == null ? '' : r.cost!.toStringAsFixed(2),
            _cell(r.notes ?? ''),
            r.photos,
          ],
    ]);

/// The service history as a document to print or hand to a buyer. Built off
/// the main isolate. [fontBytes] is the app's Inter font.
Future<Uint8List> buildPdf(
  List<ExportCar> cars, {
  required ByteData fontBytes,
  required DateTime made,
}) =>
    Isolate.run(() => _pdf(cars, fontBytes, made));

Future<Uint8List> _pdf(
  List<ExportCar> cars,
  ByteData fontBytes,
  DateTime made,
) {
  final font = pw.Font.ttf(fontBytes);
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: font, bold: font),
    title: 'CarVitals service history',
  );
  final date = DateFormat('MMM d, y', 'en_US');
  final number = NumberFormat('#,###', 'en_US');
  final money = NumberFormat.currency(locale: 'en_US', symbol: r'$');

  for (final car in cars) {
    final records = _newestFirst(car.records);
    final total = records.fold<double>(0, (sum, r) => sum + (r.cost ?? 0));
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        maxPages: 200,
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
        build: (context) => [
          pw.Text('CarVitals service history',
              style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 4),
          pw.Text(car.name, style: const pw.TextStyle(fontSize: 20)),
          if (car.vin != null && car.vin!.isNotEmpty)
            pw.Text('VIN ${car.vin}', style: const pw.TextStyle(fontSize: 10)),
          pw.Text(
            '${number.format(car.mileage)} mi on ${date.format(made)}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 14),
          if (records.isEmpty)
            pw.Text('No services logged.')
          else ...[
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Service', 'Mileage', 'Cost', 'Notes'],
              data: [
                for (final r in records)
                  [
                    date.format(r.date),
                    r.service,
                    number.format(r.mileage),
                    r.cost == null ? '' : money.format(r.cost),
                    r.notes ?? '',
                  ],
              ],
              headerStyle: const pw.TextStyle(fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.grey300),
              columnWidths: const {
                0: pw.FixedColumnWidth(72),
                1: pw.FlexColumnWidth(2),
                2: pw.FixedColumnWidth(52),
                3: pw.FixedColumnWidth(56),
                4: pw.FlexColumnWidth(3),
              },
            ),
            pw.SizedBox(height: 10),
            pw.Text(
              '${records.length} service${records.length == 1 ? '' : 's'}, '
              '${money.format(total)} recorded.',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }
  return doc.save();
}
