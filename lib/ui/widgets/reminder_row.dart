import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'press_feedback.dart';

/// A small colored dot, the service name with the vehicle under it, and the due
/// value on the right. Rows sit inside a [ReminderListCard].
class ReminderRow extends StatelessWidget {
  const ReminderRow({
    super.key,
    required this.service,
    required this.vehicleName,
    required this.valueText,
    this.isWarning = false,
    this.showDivider = true,
    this.onTap,
  });

  final String service;
  final String vehicleName;
  final String valueText;
  final bool isWarning;

  /// A 1px line under the row. The last row in a card has none.
  final bool showDivider;

  /// Opens the reminder's sheet. Null on Home, where rows are not tappable.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(
                bottom: BorderSide(
                  color: AppColors.border,
                  width: AppSpace.borderWidth,
                ),
              )
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        child: Row(
          children: [
            // Color is not the only signal: the value text says what is due.
            ExcludeSemantics(
              child: Container(
                decoration: BoxDecoration(
                  color: isWarning ? AppColors.warningFill : AppColors.primary,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const SizedBox(width: 10, height: 10),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service, style: AppText.rowTitle),
                  Text(vehicleName, style: AppText.caption),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(valueText, style: AppText.rowValue, textAlign: TextAlign.right),
          ],
        ),
      ),
    );
    return onTap == null ? row : PressFeedback(onTap: onTap, child: row);
  }
}

/// White card with a 1px border that holds the [ReminderRow]s.
class ReminderListCard extends StatelessWidget {
  const ReminderListCard({super.key, required this.rows});

  final List<ReminderRow> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
          color: AppColors.border,
          width: AppSpace.borderWidth,
        ),
        borderRadius: BorderRadius.circular(AppSpace.heroRadius),
      ),
      child: Column(children: rows),
    );
  }
}
