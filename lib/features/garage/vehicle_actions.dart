import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/form_fields.dart';
import '../../ui/widgets/press_feedback.dart';
import 'formatters.dart';
import 'garage_models.dart';

/// The "Sold or no longer own" sheet. Returns true when the car was marked sold.
Future<bool> showSoldSheet(BuildContext context, VehicleSummary vehicle) async {
  final done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpace.heroRadius),
      ),
    ),
    builder: (_) => _SoldSheet(vehicle: vehicle),
  );
  return done ?? false;
}

class _SoldSheet extends StatefulWidget {
  const _SoldSheet({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  State<_SoldSheet> createState() => _SoldSheetState();
}

class _SoldSheetState extends State<_SoldSheet> {
  late final TextEditingController _mileage =
      TextEditingController(text: '${widget.vehicle.row.currentMileage}');
  final _price = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _mileage.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1990),
      lastDate: now,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final db = AppScope.of(context).db;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    await db.markSold(
      widget.vehicle.id,
      soldDate: _date,
      soldMileage: int.tryParse(_mileage.text.trim()),
      soldPrice: double.tryParse(_price.text.trim()),
    );
    if (mounted) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text('Sold or no longer own', style: AppText.sectionTitle),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.vehicle.name} leaves your garage. Its service history '
                'and receipts are kept, and its reminders end. You can restore it later.',
                style: AppText.body,
              ),
              const SizedBox(height: 16),
              PickerField(
                label: 'Date',
                placeholder: 'Pick a date',
                value: formatDate(_date),
                onTap: _pickDate,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Mileage at sale',
                controller: _mileage,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(7),
                ],
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Sale price (optional)',
                controller: _price,
                hint: '0',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Mark as sold',
                large: true,
                onTap: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks before deleting a car for good. Returns true when it was deleted.
Future<bool> confirmDeleteVehicle(
  BuildContext context,
  VehicleSummary vehicle,
) async {
  final db = AppScope.of(context).db;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final count = vehicle.records.length;
      return Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: AppSpace.screenSide),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpace.heroRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Delete ${vehicle.name}?', style: AppText.sectionTitle),
              ),
              const SizedBox(height: 8),
              Text(
                count == 0
                    ? 'This removes the car and its reminders for good. '
                        'It cannot be undone.'
                    : 'This removes the car, its reminders and '
                        '$count service ${count == 1 ? 'record' : 'records'} '
                        'for good. It cannot be undone. '
                        'If you only sold it, choose Sold or no longer own instead.',
                style: AppText.body,
              ),
              const SizedBox(height: 20),
              DangerButton(
                label: 'Delete car and records',
                onTap: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: 10),
              OutlineButton(
                label: 'Cancel',
                onTap: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (confirmed != true) return false;
  // No scheduled notifications exist yet. Phase 4 must cancel this car's
  // notifications here before the delete.
  await db.deleteVehicle(vehicle.id);
  return true;
}

/// A tappable row for a menu sheet.
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return PressFeedback(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpace.minTap + 4),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.screenSide,
          vertical: 10,
        ),
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: destructive
              ? AppText.pickerRow.copyWith(color: AppColors.dangerText)
              : AppText.pickerRow,
        ),
      ),
    );
  }
}
