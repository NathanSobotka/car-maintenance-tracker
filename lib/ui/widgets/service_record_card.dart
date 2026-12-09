import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Service name, date and mileage under it, cost on the right.
class ServiceRecordCard extends StatelessWidget {
  const ServiceRecordCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.costText,
  });

  final String title;
  final String subtitle;
  final String costText;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
          color: AppColors.border,
          width: AppSpace.borderWidth,
        ),
        borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.recordTitle),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.caption),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(costText, style: AppText.recordCost),
          ],
        ),
      ),
    );
  }
}
