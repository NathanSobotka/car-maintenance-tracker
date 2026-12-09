import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// 10px tall bar with a rounded track. The fill color follows the status.
class StatusProgressBar extends StatelessWidget {
  const StatusProgressBar({
    super.key,
    required this.status,
    required this.progress,
  });

  final VehicleStatus status;

  /// 0 to 1, capped at 1.
  final double progress;

  static const double _height = 10;
  static const double _radius = 5;

  @override
  Widget build(BuildContext context) {
    final value = progress.clamp(0.0, 1.0);
    return Semantics(
      label: 'Progress to next service',
      value: '${(value * 100).round()} percent',
      child: ExcludeSemantics(
        child: Container(
          height: _height,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(_radius),
          ),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: status.fill,
                borderRadius: BorderRadius.circular(_radius),
              ),
              child: const SizedBox(height: _height),
            ),
          ),
        ),
      ),
    );
  }
}
