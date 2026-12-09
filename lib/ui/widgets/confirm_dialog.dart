import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_buttons.dart';

/// A confirm dialog for something that cannot be undone. Returns true when the
/// user taps the red button.
Future<bool> showDestructiveDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpace.screenSide),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpace.heroRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: AppText.sectionTitle),
            ),
            const SizedBox(height: 8),
            Text(body, style: AppText.body),
            const SizedBox(height: 20),
            DangerButton(
              label: confirmLabel,
              onTap: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 10),
            OutlineButton(
              label: 'Cancel',
              onTap: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    ),
  );
  return confirmed ?? false;
}
