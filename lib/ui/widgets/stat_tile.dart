import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Value on top, small label below. Three sit in a row on the detail screen.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label});

  final String value;
  final String label;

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
