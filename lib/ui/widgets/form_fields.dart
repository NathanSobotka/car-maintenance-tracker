import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'press_feedback.dart';

OutlineInputBorder _border(Color color, [double width = AppSpace.borderWidth]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpace.cardButtonRadius),
      borderSide: BorderSide(color: color, width: width),
    );

/// The label above a field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: AppText.fieldLabel),
      );
}

/// A labeled text box.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.validator,
    this.maxLength,
    this.maxLines = 1,
    this.textInputAction = TextInputAction.next,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;

  /// A short line under the box, for example where a value comes from.
  final String? helper;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final int? maxLength;
  final int maxLines;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          textInputAction: textInputAction,
          inputFormatters: inputFormatters,
          validator: validator,
          maxLength: maxLength,
          maxLines: maxLines,
          minLines: 1,
          style: AppText.fieldValue,
          cursorColor: AppColors.primary,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppText.fieldHint,
            helperText: helper,
            helperStyle: AppText.caption,
            errorStyle: AppText.fieldError,
            counterText: '',
            filled: true,
            fillColor: AppColors.surface,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            enabledBorder: _border(AppColors.outline),
            focusedBorder: _border(AppColors.primary, 2),
            errorBorder: _border(AppColors.dangerText),
            focusedErrorBorder: _border(AppColors.dangerText, 2),
          ),
        ),
      ],
    );
  }
}

/// Looks like a text box but opens a list sheet when tapped.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.onTap,
    this.value,
    this.errorText,
  });

  final String label;
  final String placeholder;
  final String? value;
  final String? errorText;

  /// Null greys the field out.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        PressFeedback(
          onTap: onTap,
          child: Semantics(
            button: true,
            enabled: enabled,
            label: label,
            value: value,
            child: Container(
              constraints: const BoxConstraints(minHeight: 50),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: enabled ? AppColors.surface : AppColors.background,
                borderRadius: BorderRadius.circular(AppSpace.cardButtonRadius),
                border: Border.all(
                  color:
                      errorText == null ? AppColors.outline : AppColors.dangerText,
                  width: AppSpace.borderWidth,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value ?? placeholder,
                      style: value == null
                          ? AppText.fieldHint
                          : AppText.fieldValue,
                    ),
                  ),
                  const Icon(
                    Icons.expand_more,
                    size: 22,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(errorText!, style: AppText.fieldError),
          ),
      ],
    );
  }
}

/// One choice in a picker sheet.
class PickerOption<T> {
  const PickerOption(this.value, this.label);

  final T value;
  final String label;
}

/// Opens a bottom sheet list. Returns the chosen value, or null when dismissed.
/// [actionLabel] adds a last row such as "Type it instead", which returns
/// [actionValue].
Future<T?> showPickerSheet<T>(
  BuildContext context, {
  required String title,
  required List<PickerOption<T>> options,
  T? selected,
  String? actionLabel,
  T? actionValue,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpace.heroRadius),
      ),
    ),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.7,
    ),
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screenSide,
              0,
              AppSpace.screenSide,
              8,
            ),
            child: Semantics(
              header: true,
              child: Text(title, style: AppText.sectionTitle),
            ),
          ),
          Flexible(
            // Lazy, so a long list of models stays smooth.
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: options.length,
              itemBuilder: (context, i) {
                final option = options[i];
                return _SheetRow(
                  label: option.label,
                  style: AppText.pickerRow,
                  selected: option.value == selected,
                  onTap: () => Navigator.of(context).pop(option.value),
                );
              },
            ),
          ),
          // Pinned under the list so it is never buried below a long list.
          if (actionLabel != null) ...[
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            _SheetRow(
              label: actionLabel,
              style: AppText.pickerAction,
              onTap: () => Navigator.of(context).pop(actionValue),
            ),
          ],
        ],
      ),
    ),
  );
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.label,
    required this.style,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final TextStyle style;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return PressFeedback(
      onTap: onTap,
      child: Semantics(
        selected: selected,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpace.minTap + 4),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.screenSide,
            vertical: 10,
          ),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Expanded(child: Text(label, style: style)),
              if (selected)
                const Icon(Icons.check, size: 20, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
