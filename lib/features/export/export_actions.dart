import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/export.dart';
import '../../ui/widgets/form_fields.dart';
import '../garage/garage_models.dart';

enum ExportFormat { pdf, csv }

ExportCar _exportCar(VehicleSummary v) => ExportCar(
      name: v.name,
      vin: v.row.vin,
      mileage: v.row.currentMileage,
      records: [
        for (final r in v.records)
          ExportRecord(
            date: r.date,
            service: r.title,
            mileage: r.mileage,
            cost: r.cost,
            notes: r.notes,
            photos: r.photos.length,
          ),
      ],
    );

/// Makes the file for [cars] and opens the share sheet. The file stays in the
/// cache, because the receiving app may read it after the sheet closes.
Future<void> exportHistory(
  BuildContext context,
  ExportFormat format,
  List<VehicleSummary> cars,
) async {
  final share = AppScope.of(context).exportShare;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final data = [for (final v in cars) _exportCar(v)];
    final now = DateTime.now();
    final who = cars.length == 1
        ? cars.single.name.replaceAll(RegExp(r'[^A-Za-z0-9 \-]'), '').trim()
        : 'all cars';
    final dir = await share.temp();
    final file = File('${dir.path}${Platform.pathSeparator}'
        'CarVitals history $who.${format.name}');
    if (format == ExportFormat.csv) {
      await file.writeAsString(buildCsv(data));
    } else {
      final font = await rootBundle.load('assets/fonts/Inter.ttf');
      await file.writeAsBytes(
          await buildPdf(data, fontBytes: font, made: now));
    }
    await share.share(
      file,
      format == ExportFormat.csv ? 'text/csv' : 'application/pdf',
    );
  } catch (e) {
    debugPrint('CarVitals: export failed: $e');
    messenger.showSnackBar(
      const SnackBar(content: Text('The export could not be made.')),
    );
  }
}

/// Asks which car (sold cars too, for a buyer), then exports.
Future<void> chooseAndExport(BuildContext context, ExportFormat format) async {
  final data = AppScope.of(context).garage.data;
  final cars = [...?data?.vehicles, ...?data?.sold];
  if (cars.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Add a car first.')),
    );
    return;
  }
  var chosen = cars;
  if (cars.length > 1) {
    // 0 stands for every car: null means the sheet was dismissed.
    final id = await showPickerSheet<int>(
      context,
      title: 'Which car?',
      options: [
        const PickerOption(0, 'All cars'),
        for (final c in cars) PickerOption(c.id, c.name),
      ],
    );
    if (id == null || !context.mounted) return;
    if (id != 0) chosen = [for (final c in cars) if (c.id == id) c];
  }
  await exportHistory(context, format, chosen);
}
