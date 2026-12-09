import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/confirm_dialog.dart';
import '../../ui/widgets/press_feedback.dart';
import 'garage_models.dart';

/// A receipt photo full screen, with pinch to zoom and a delete action.
class ReceiptViewerScreen extends StatelessWidget {
  const ReceiptViewerScreen({super.key, required this.photo});

  final ReceiptImage photo;

  static Route<void> route(ReceiptImage photo) => MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ReceiptViewerScreen(photo: photo),
      );

  Future<void> _delete(BuildContext context) async {
    final scope = AppScope.of(context);
    final navigator = Navigator.of(context);
    final confirmed = await showDestructiveDialog(
      context,
      title: 'Delete this photo?',
      body: 'The receipt photo is removed from this record. '
          'It cannot be undone.',
      confirmLabel: 'Delete photo',
    );
    if (!confirmed) return;
    await scope.db.deleteReceiptPhoto(photo.id);
    await scope.receipts.deleteFiles([photo.path]);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.viewerBackground,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Center(
                  child: Image.file(
                    File(photo.path),
                    fit: BoxFit.contain,
                    semanticLabel: 'Receipt photo',
                    errorBuilder: (_, _, _) => Text(
                      'This photo could not be opened.',
                      style: AppText.body.copyWith(color: AppColors.onPrimary),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: AppSpace.screenSide,
              right: AppSpace.screenSide,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PressFeedback(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      constraints:
                          const BoxConstraints(minHeight: AppSpace.minTap),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Close',
                        style: AppText.link.copyWith(color: AppColors.onPrimary),
                      ),
                    ),
                  ),
                  PressFeedback(
                    onTap: () => _delete(context),
                    child: Container(
                      constraints:
                          const BoxConstraints(minHeight: AppSpace.minTap),
                      alignment: Alignment.centerRight,
                      child: Text(
                        'Delete',
                        style: AppText.link.copyWith(color: AppColors.dangerBg),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
