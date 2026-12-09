import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'press_feedback.dart';

class _ButtonShell extends StatelessWidget {
  const _ButtonShell({
    required this.label,
    required this.onTap,
    required this.style,
    required this.background,
    required this.height,
    required this.radius,
    this.borderColor,
    this.horizontalPadding = 0,
  });

  final String label;
  final VoidCallback? onTap;
  final TextStyle style;
  final Color background;
  final Color? borderColor;
  final double height;
  final double radius;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return PressFeedback(
      onTap: onTap,
      child: Container(
        // minHeight, not height, so large text sizes can grow the button.
        constraints: BoxConstraints(minHeight: height),
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(radius),
          border: borderColor == null
              ? null
              : Border.all(color: borderColor!, width: AppSpace.borderWidth),
        ),
        child: Text(label, style: style, textAlign: TextAlign.center),
      ),
    );
  }
}

/// Filled blue. The one main action on a screen.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.large = false,
  });

  final String label;
  final VoidCallback? onTap;

  /// The full width floating button: height 52, radius 26, 16 bold.
  final bool large;

  @override
  Widget build(BuildContext context) {
    return _ButtonShell(
      label: label,
      onTap: onTap,
      style: large
          ? AppText.buttonLarge
          : AppText.button(AppColors.onPrimary),
      background: AppColors.primary,
      height: large ? 52 : AppSpace.minTap,
      radius: large ? AppSpace.mainButtonRadius : AppSpace.cardButtonRadius,
    );
  }
}

/// White with a 1px outline border.
class OutlineButton extends StatelessWidget {
  const OutlineButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return _ButtonShell(
      label: label,
      onTap: onTap,
      style: AppText.button(AppColors.text),
      background: AppColors.surface,
      borderColor: AppColors.outline,
      height: AppSpace.minTap,
      radius: AppSpace.cardButtonRadius,
    );
  }
}

/// Filled red, only for actions that cannot be undone.
class DangerButton extends StatelessWidget {
  const DangerButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return _ButtonShell(
      label: label,
      onTap: onTap,
      style: AppText.button(AppColors.onPrimary),
      background: AppColors.dangerText,
      height: AppSpace.minTap,
      radius: AppSpace.cardButtonRadius,
    );
  }
}

/// Pale blue, for example "Add car". Hugs its text.
class SoftButton extends StatelessWidget {
  const SoftButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return _ButtonShell(
      label: label,
      onTap: onTap,
      style: AppText.buttonSmall,
      background: AppColors.primarySoft,
      height: AppSpace.minTap,
      radius: AppSpace.addCarRadius,
      horizontalPadding: 16,
    );
  }
}
