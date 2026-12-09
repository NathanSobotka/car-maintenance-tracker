import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/receipt_storage.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/confirm_dialog.dart';
import '../../ui/widgets/form_fields.dart';
import '../../ui/widgets/info_card.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/receipt_thumb.dart';
import '../../ui/widgets/section_title.dart';
import 'formatters.dart';
import 'garage_models.dart';
import 'receipt_viewer_screen.dart';

/// One service record: its details and receipt photos.
class ServiceRecordScreen extends StatelessWidget {
  const ServiceRecordScreen({
    super.key,
    required this.vehicleId,
    required this.recordId,
  });

  final int vehicleId;
  final int recordId;

  static Route<void> route(int vehicleId, int recordId) =>
      MaterialPageRoute<void>(
        builder: (_) =>
            ServiceRecordScreen(vehicleId: vehicleId, recordId: recordId),
      );

  ServiceRecordSummary? _find(GarageData? data) {
    final records = data?.vehicleById(vehicleId)?.records ?? const [];
    for (final r in records) {
      if (r.id == recordId) return r;
    }
    return null;
  }

  Future<void> _addReceipt(BuildContext context) async {
    final scope = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final source = await showPickerSheet<ReceiptSource>(
      context,
      title: 'Add receipt',
      options: const [
        PickerOption(ReceiptSource.camera, 'Take a photo'),
        PickerOption(ReceiptSource.gallery, 'Choose from gallery'),
      ],
    );
    if (source == null) return;
    try {
      final path = await scope.receipts.pickAndSave(source);
      if (path != null) await scope.db.addReceiptPhoto(recordId, path);
    } on PlatformException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the camera or gallery.')),
      );
    }
  }

  Future<void> _delete(BuildContext context, ServiceRecordSummary record) async {
    final scope = AppScope.of(context);
    final navigator = Navigator.of(context);
    final confirmed = await showDestructiveDialog(
      context,
      title: 'Delete ${record.title}?',
      body: record.photos.isEmpty
          ? 'This removes the record from the history. It cannot be undone.'
          : 'This removes the record and its '
              '${record.photos.length} receipt '
              '${record.photos.length == 1 ? 'photo' : 'photos'}. '
              'It cannot be undone.',
      confirmLabel: 'Delete record',
    );
    if (!confirmed) return;
    final paths = await scope.db.deleteServiceRecord(record.id);
    await scope.receipts.deleteFiles(paths);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).garage;
    return ColoredBox(
      color: AppColors.background,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final record = _find(store.data);
          // Null while loading, and right after the record is deleted.
          if (record == null) return const SizedBox.expand();
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screenSide,
                  AppSpace.detailTop,
                  AppSpace.screenSide,
                  24,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PressFeedback(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Container(
                          constraints:
                              const BoxConstraints(minHeight: AppSpace.minTap),
                          alignment: Alignment.centerLeft,
                          child: Text('Back', style: AppText.link),
                        ),
                      ),
                      Semantics(
                        header: true,
                        child: Text(record.title, style: AppText.detailTitle),
                      ),
                      const SizedBox(height: 14),
                      InfoCard(
                        rows: [
                          InfoRow('Date', formatDate(record.date)),
                          InfoRow('Mileage', formatMiles(record.mileage),
                              source: 'Entered by you'),
                          InfoRow(
                            'Cost',
                            record.cost == null
                                ? null
                                : formatMoney(record.cost!),
                          ),
                          if (record.notes != null)
                            InfoRow('Notes', record.notes),
                        ],
                      ),
                      const SectionTitle('Receipts'),
                      if (record.photos.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text('No receipts yet.', style: AppText.body),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final photo in record.photos)
                                ReceiptThumb(
                                  path: photo.path,
                                  onTap: () => Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  ).push(ReceiptViewerScreen.route(photo)),
                                ),
                            ],
                          ),
                        ),
                      OutlineButton(
                        label: 'Add receipt',
                        onTap: () => _addReceipt(context),
                      ),
                      const SizedBox(height: 28),
                      PressFeedback(
                        onTap: () => _delete(context, record),
                        child: Container(
                          constraints:
                              const BoxConstraints(minHeight: AppSpace.minTap),
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Delete record',
                            style: AppText.link
                                .copyWith(color: AppColors.dangerText),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
