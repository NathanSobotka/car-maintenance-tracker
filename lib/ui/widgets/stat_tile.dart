import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'motion_widgets.dart';

/// Value on top, small label below. Three sit in a row on the detail screen.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.countTo,
    this.format,
  });

  final String value;
  final String label;

  /// When set, the value counts up to this number, shown through [format].
  final num? countTo;
  final String Function(num value)? format;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
          color: AppColors.border,
          width: AppSpace.borderWidth,
        ),
        borderRadius: BorderRadius.circular(AppSpace.statTileRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (countTo != null && format != null)
              CountUpText(
                value: countTo!,
                format: format!,
                style: AppText.statValue,
              )
            else
              Text(value, style: AppText.statValue),
            const SizedBox(height: 2),
            // Can wrap to two lines, for example "Spent this year".
            Text(label, style: AppText.captionSmall),
          ],
        ),
      ),
    );
  }
}
