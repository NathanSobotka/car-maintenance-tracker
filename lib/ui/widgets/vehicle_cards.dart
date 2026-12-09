import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_buttons.dart';
import 'press_feedback.dart';
import 'status_chip.dart';
import 'status_progress_bar.dart';

BoxDecoration _cardDecoration() => BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border, width: AppSpace.borderWidth),
      borderRadius: BorderRadius.circular(AppSpace.heroRadius),
    );

/// The car with the most urgent reminder: name, mileage, status chip, progress
/// bar with a caption, and two buttons. From the Home mockup. Not used since
/// the user chose compact cards for every car on Home; kept to bring back.
class VehicleHeroCard extends StatelessWidget {
  const VehicleHeroCard({
    super.key,
    required this.name,
    required this.mileageText,
    required this.status,
    required this.statusText,
    this.progress,
    this.progressCaption,
    required this.onOpen,
    required this.onUpdateMileage,
    required this.onLogService,
  });

  final String name;
  final String mileageText;
  final VehicleStatus status;
  final String statusText;

  /// Null hides the bar and its caption.
  final double? progress;
  final String? progressCaption;
  final VoidCallback onOpen;
  final VoidCallback onUpdateMileage;
  final VoidCallback onLogService;

  @override
  Widget build(BuildContext context) {
    return PressFeedback(
      onTap: onOpen,
      child: Container(
        decoration: _cardDecoration(),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: AppText.cardTitle),
              const SizedBox(height: 2),
              Text(mileageText, style: AppText.bodyLarge),
              const SizedBox(height: 12),
              StatusChip(status: status, text: statusText),
              if (progress != null) ...[
                const SizedBox(height: 14),
                StatusProgressBar(status: status, progress: progress!),
                if (progressCaption != null) ...[
                  const SizedBox(height: 8),
                  Text(progressCaption!, style: AppText.caption),
                ],
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      label: 'Update mileage',
                      onTap: onUpdateMileage,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlineButton(
                      label: 'Log service',
                      onTap: onLogService,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A car on Home and the Reminders tab: name and a line of detail on the left,
/// a short status chip on the right. When something is due, [statusText]
/// ("Oil change due in 350 mi") shows as a third line in the status color.
class VehicleCompactCard extends StatelessWidget {
  const VehicleCompactCard({
    super.key,
    required this.name,
    required this.mileageText,
    required this.status,
    required this.statusText,
    required this.onOpen,
    this.openRecalls = 0,
    this.whereText,
  });

  final String name;
  final String mileageText;
  final VehicleStatus status;
  final String statusText;
  final VoidCallback onOpen;

  /// Recalls not yet marked fixed. Shown in words, in the danger color.
  final int openRecalls;

  /// "Driving now" or "Parked 2 h ago", for cars tracked over Bluetooth.
  final String? whereText;

  bool get _showStatusLine => status != VehicleStatus.allCaughtUp;

  @override
  Widget build(BuildContext context) {
    return PressFeedback(
      onTap: onOpen,
      child: Container(
        decoration: _cardDecoration(),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppText.cardTitleSmall),
                    const SizedBox(height: 2),
                    Text(mileageText, style: AppText.body),
                    if (_showStatusLine) ...[
                      const SizedBox(height: 2),
                      Text(
                        statusText,
                        style: AppText.body.copyWith(color: status.foreground),
                      ),
                    ],
                    if (whereText != null) ...[
                      const SizedBox(height: 2),
                      Text(whereText!, style: AppText.caption),
                    ],
                    if (openRecalls > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        openRecalls == 1
                            ? '1 open recall'
                            : '$openRecalls open recalls',
                        style: AppText.body.copyWith(color: AppColors.dangerText),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              StatusChip(status: status, text: status.label),
            ],
          ),
        ),
      ),
    );
  }
}
