import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/form_fields.dart';
import 'formatters.dart';
import 'garage_models.dart';

/// A small sheet with one number field. Every number typed here becomes a
/// mileage reading. Returns true when it saved.
Future<bool> showUpdateMileageSheet(
  BuildContext context,
  VehicleSummary vehicle,
) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpace.heroRadius),
      ),
    ),
    builder: (_) => _UpdateMileageSheet(vehicle: vehicle),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Mileage updated.')));
  }
  return saved ?? false;
}

class _UpdateMileageSheet extends StatefulWidget {
  const _UpdateMileageSheet({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  State<_UpdateMileageSheet> createState() => _UpdateMileageSheetState();
}

class _UpdateMileageSheetState extends State<_UpdateMileageSheet> {
  final _mileage = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void dispose() {
    _mileage.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final db = AppScope.of(context).db;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    await db.recordMileage(widget.vehicle.id, int.parse(_mileage.text.trim()));
    if (mounted) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.vehicle.row.currentMileage;
    return SafeArea(
      child: Padding(
        // Lifts the sheet above the keyboard.
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screenSide,
            0,
            AppSpace.screenSide,
            20,
          ),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text('Update mileage', style: AppText.sectionTitle),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.vehicle.name} is at ${formatMiles(current)}. '
                  'Type what the odometer shows now.',
                  style: AppText.body,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Odometer',
                  controller: _mileage,
                  hint: formatNumber(current),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(7),
                  ],
                  validator: (v) {
                    final miles = int.tryParse(v?.trim() ?? '');
                    if (miles == null) return 'Enter the odometer reading';
                    if (miles < current) {
                      return 'That is lower than ${formatMiles(current)}. '
                          'Check the odometer.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Save mileage',
                  large: true,
                  onTap: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
