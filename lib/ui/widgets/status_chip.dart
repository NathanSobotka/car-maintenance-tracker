import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Rounded label for a vehicle's status. The text says the status in words, so
/// color is never the only signal.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, required this.text});

  final VehicleStatus status;
  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: BorderRadius.circular(AppSpace.chipRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
        child: Text(text, style: AppText.chip(status.foreground)),
      ),
    );
  }
}
