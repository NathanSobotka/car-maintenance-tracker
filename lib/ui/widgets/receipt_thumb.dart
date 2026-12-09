import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'press_feedback.dart';

/// A square receipt thumbnail. The image is decoded at thumbnail size, not full
/// size, so a row of them stays light.
class ReceiptThumb extends StatelessWidget {
  const ReceiptThumb({
    super.key,
    required this.path,
    this.size = 88,
    this.onTap,
    this.onRemove,
  });

  final String path;
  final double size;
  final VoidCallback? onTap;

  /// Shows a small remove button in the corner when set.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(AppSpace.cardButtonRadius),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(
            color: AppColors.border,
            width: AppSpace.borderWidth,
          ),
          borderRadius: BorderRadius.circular(AppSpace.cardButtonRadius),
        ),
        child: Image.file(
          File(path),
          fit: BoxFit.cover,
          cacheWidth: pixels,
          gaplessPlayback: true,
          semanticLabel: 'Receipt photo',
          errorBuilder: (_, _, _) => const Icon(
            Icons.image_not_supported_outlined,
            color: AppColors.textMuted,
          ),
        ),
      ),
    );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: onTap == null
                ? image
                : PressFeedback(onTap: onTap, child: image),
          ),
          if (onRemove != null)
            Positioned(
              top: 0,
              right: 0,
              child: PressFeedback(
                onTap: onRemove,
                child: Semantics(
                  button: true,
                  label: 'Remove photo',
                  child: Container(
                    width: AppSpace.minTap,
                    height: AppSpace.minTap,
                    alignment: Alignment.topRight,
                    padding: const EdgeInsets.all(4),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: AppColors.text,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 16,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
