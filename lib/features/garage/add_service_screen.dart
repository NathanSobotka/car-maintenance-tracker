import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/receipt_storage.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/swipe_away.dart';
import '../../ui/widgets/form_fields.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/receipt_thumb.dart';
import '../../ui/widgets/section_title.dart';
import 'formatters.dart';
import 'garage_models.dart';
import 'service_types.dart';

/// Log a service: a type, a date, the mileage, and optionally a cost, notes and
/// receipt photos. The buttons at the top log a common service in one tap.
class AddServiceScreen extends StatefulWidget {
  const AddServiceScreen({super.key, required this.vehicle});

  final VehicleSummary vehicle;

  static Route<void> route(VehicleSummary vehicle) => MaterialPageRoute<void>(
        builder: (_) => AddServiceScreen(vehicle: vehicle),
      );

  @override
  State<AddServiceScreen> createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  final _form = GlobalKey<FormState>();
  late final _mileage =
      TextEditingController(text: '${widget.vehicle.row.currentMileage}');
  final _typed = TextEditingController();
  final _cost = TextEditingController();
  final _notes = TextEditingController();

  String? _type;
  bool _typeIsTyped = false;
  String? _typeError;
  DateTime _date = DateTime.now();
  final List<String> _photos = [];
  bool _saving = false;
  bool _saved = false;
  ReceiptStorage? _storage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _storage = AppScope.of(context).receipts;
  }

  @override
  void dispose() {
    // Photos picked but never saved would be orphaned files.
    if (!_saved && _photos.isNotEmpty) _storage?.deleteFiles(_photos);
    for (final c in [_mileage, _typed, _cost, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickType() async {
    final picked = await showPickerSheet<String>(
      context,
      title: 'Service',
      options: [for (final t in serviceTypes) PickerOption(t, t)],
      selected: _type,
      actionLabel: 'Not listed, type it',
      actionValue: '',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _typeError = null;
      if (picked.isEmpty) {
        _typeIsTyped = true;
        _type = null;
      } else {
        _type = picked;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _addReceipt() async {
    final source = await showPickerSheet<ReceiptSource>(
      context,
      title: 'Add receipt',
      options: const [
        PickerOption(ReceiptSource.camera, 'Take a photo'),
        PickerOption(ReceiptSource.gallery, 'Choose from gallery'),
      ],
    );
    if (source == null || !mounted) return;
    final storage = _storage!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await storage.pickAndSave(source);
      if (path != null && mounted) {
        setState(() => _photos.add(path));
      } else if (path != null) {
        await storage.deleteFiles([path]);
      }
    } on PlatformException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the camera or gallery.')),
      );
    }
  }

  void _removePhoto(String path) {
    setState(() => _photos.remove(path));
    _storage?.deleteFiles([path]);
  }

  /// Logs [type] today at the current mileage, then offers Undo.
  Future<void> _quickLog(String type) async {
    final scope = AppScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final vehicle = widget.vehicle;
    final id = await scope.db.addServiceRecord(
      vehicleId: vehicle.id,
      type: type,
      serviceDate: DateTime.now(),
      mileage: vehicle.row.currentMileage,
    );
    _saved = true;
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          // Swipe sideways to dismiss, as well as the default swipe down.
          dismissDirection: DismissDirection.horizontal,
          content: SwipeAway(
            child: Text(
              'Logged $type at ${formatMiles(vehicle.row.currentMileage)}.',
            ),
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => scope.db.deleteServiceRecord(id),
          ),
        ),
      );
  }

  Future<void> _save() async {
    final formOk = _form.currentState!.validate();
    final typeMissing = !_typeIsTyped && _type == null;
    setState(() => _typeError = typeMissing ? 'Pick a service' : null);
    if (!formOk || typeMissing) return;

    final db = AppScope.of(context).db;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);

    final notes = _notes.text.trim();
    await db.addServiceRecord(
      vehicleId: widget.vehicle.id,
      type: _typeIsTyped ? _typed.text.trim() : _type!,
      serviceDate: _date,
      mileage: int.parse(_mileage.text.trim()),
      cost: double.tryParse(_cost.text.trim()),
      notes: notes.isEmpty ? null : notes,
      photoPaths: _photos,
    );
    _saved = true;
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screenSide,
          AppSpace.detailTop,
          AppSpace.screenSide,
          24,
        ),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PressFeedback(
                onTap: () => Navigator.of(context).maybePop(),
                child: Container(
                  constraints: const BoxConstraints(minHeight: AppSpace.minTap),
                  alignment: Alignment.centerLeft,
                  child: Text('Cancel', style: AppText.link),
                ),
              ),
              Semantics(
                header: true,
                child: Text('Add service', style: AppText.detailTitle),
              ),
              const SizedBox(height: 2),
              Text(widget.vehicle.name, style: AppText.body),
              const SectionTitle('Quick log'),
              Text(
                'One tap logs it today at '
                '${formatMiles(widget.vehicle.row.currentMileage)}.',
                style: AppText.caption,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in quickLogTypes)
                    SoftButton(label: type, onTap: () => _quickLog(type)),
                ],
              ),
              const SectionTitle('Or fill in the details'),
              if (_typeIsTyped)
                AppTextField(
                  label: 'Service',
                  controller: _typed,
                  hint: 'For example Wheel bearing',
                  textCapitalization: TextCapitalization.sentences,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter the service'
                      : null,
                )
              else
                PickerField(
                  label: 'Service',
                  placeholder: 'Pick a service',
                  value: _type,
                  errorText: _typeError,
                  onTap: _pickType,
                ),
              if (_typeIsTyped)
                Align(
                  alignment: Alignment.centerLeft,
                  child: PressFeedback(
                    onTap: () => setState(() {
                      _typeIsTyped = false;
                      _typed.clear();
                    }),
                    child: Container(
                      constraints:
                          const BoxConstraints(minHeight: AppSpace.minTap),
                      alignment: Alignment.centerLeft,
                      child: Text('Pick from the list instead',
                          style: AppText.link),
                    ),
                  ),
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
                label: 'Mileage',
                controller: _mileage,
                keyboardType: TextInputType.number,
                helper: 'Entered by you. It also updates the car\'s mileage '
                    'if it is higher.',
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(7),
                ],
                validator: (v) => int.tryParse(v?.trim() ?? '') == null
                    ? 'Enter the mileage'
                    : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Cost (optional)',
                controller: _cost,
                hint: '0',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty || double.tryParse(t) != null) return null;
                  return 'Enter a number, for example 74.50';
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Notes (optional)',
                controller: _notes,
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                maxLines: 4,
              ),
              const SizedBox(height: 16),
              const FieldLabel('Receipts (optional)'),
              if (_photos.isNotEmpty) ...[
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final path in _photos)
                      ReceiptThumb(
                        path: path,
                        onRemove: () => _removePhoto(path),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              OutlineButton(label: 'Add receipt', onTap: _addReceipt),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Save service',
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
