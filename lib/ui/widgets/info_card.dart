import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// One labeled value in an [InfoCard]. [source] says where the value came from,
/// for example "Entered by you". It is hidden when [value] is empty.
class InfoRow {
  const InfoRow(this.label, this.value, {this.source});

  final String label;
  final String? value;
  final String? source;
}

/// A white card of labeled values with dividers between them.
class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.rows});

  final List<InfoRow> rows;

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
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : const Border(
                        bottom: BorderSide(
                          color: AppColors.border,
                          width: AppSpace.borderWidth,
                        ),
                      ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rows[i].label, style: AppText.caption),
                  const SizedBox(height: 2),
                  Text(rows[i].value ?? 'Not set', style: AppText.rowValue),
                  if (rows[i].source != null && rows[i].value != null)
                    Text(rows[i].source!, style: AppText.captionSmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
