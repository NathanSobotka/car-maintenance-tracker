import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../logic/reminder_engine.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/swipe_away.dart';
import '../../ui/widgets/confirm_dialog.dart';
import '../../ui/widgets/form_fields.dart';
import '../../ui/widgets/press_feedback.dart';
import '../garage/formatters.dart';
import '../garage/garage_models.dart';
import '../garage/service_types.dart';
import '../garage/vehicle_actions.dart';

Future<T?> _sheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpace.heroRadius),
        ),
      ),
      builder: (_) => child,
    );

/// Padding and keyboard lift shared by the sheets.
class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
            children: children,
          ),
        ),
      ),
    );
  }
}

Widget _title(String text) => Semantics(
      header: true,
      child: Text(text, style: AppText.sectionTitle),
    );

List<TextInputFormatter> _digits(int max) => [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(max),
    ];

int? _parse(TextEditingController c) => int.tryParse(c.text.trim());

/// Opens the right sheet for a reminder row: the interval editor for a
/// schedule item, Mark done or Delete for the user's own reminder.
Future<void> openReminderSheet(
  BuildContext context,
  VehicleSummary vehicle,
  ReminderSummary reminder,
) async {
  final item = reminder.item;
  if (item == null) return;
  if (item.kind == DueKind.schedule) {
    MaintenanceInterval? interval;
    for (final i in vehicle.intervals) {
      if (i.id == item.sourceId) interval = i;
    }
    if (interval == null) return;
    await _sheet<void>(
      context,
      _IntervalSheet(vehicle: vehicle, interval: interval, item: item),
    );
  } else {
    await _customReminderMenu(context, item);
  }
}

// ---------------------------------------------------------------------------
// Schedule: edit one service's interval.
// ---------------------------------------------------------------------------

class _IntervalSheet extends StatefulWidget {
  const _IntervalSheet({
    required this.vehicle,
    required this.interval,
    required this.item,
  });

  final VehicleSummary vehicle;
  final MaintenanceInterval interval;
  final DueItem item;

  @override
  State<_IntervalSheet> createState() => _IntervalSheetState();
}

class _IntervalSheetState extends State<_IntervalSheet> {
  late final _miles = TextEditingController(
    text: widget.interval.intervalMiles?.toString() ?? '',
  );
  late final _months = TextEditingController(
    text: widget.interval.intervalMonths?.toString() ?? '',
  );
  late bool _enabled = widget.interval.enabled;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // The preview follows the typing.
    _miles.addListener(_changed);
    _months.addListener(_changed);
  }

  void _changed() => setState(() => _error = null);

  @override
  void dispose() {
    _miles.dispose();
    _months.dispose();
    super.dispose();
  }

  bool get _isDefault =>
      !widget.interval.isCustom &&
      _parse(_miles) == widget.interval.defaultMiles &&
      _parse(_months) == widget.interval.defaultMonths;

  /// "Next oil change moves from 51,000 mi to 53,000 mi" (DESIGN.md).
  String? _preview() {
    final last = widget.item.lastDone;
    if (last == null) return null;
    final p = previewIntervalChange(
      lastDone: last,
      oldMiles: widget.interval.intervalMiles,
      oldMonths: widget.interval.intervalMonths,
      newMiles: _parse(_miles),
      newMonths: _parse(_months),
    );
    final lines = <String>[];
    final name = widget.interval.serviceType;
    if (p.fromMileage != p.toMileage) {
      lines.add(p.toMileage == null
          ? 'Next $name no longer goes by miles.'
          : p.fromMileage == null
              ? 'Next $name will be due at ${formatMiles(p.toMileage!)}.'
              : 'Next $name moves from ${formatMiles(p.fromMileage!)} '
                  'to ${formatMiles(p.toMileage!)}.');
    }
    if (p.fromDate != p.toDate) {
      lines.add(p.toDate == null
          ? 'It no longer goes by date.'
          : p.fromDate == null
              ? 'It will be due by ${formatDate(p.toDate!)}.'
              : 'The date moves from ${formatDate(p.fromDate!)} '
                  'to ${formatDate(p.toDate!)}.');
    }
    return lines.isEmpty ? null : lines.join(' ');
  }

  Future<void> _save() async {
    final miles = _parse(_miles);
    final months = _parse(_months);
    if (_enabled && miles == null && months == null) {
      setState(() => _error = 'Enter miles, months or both.');
      return;
    }
    if ((miles != null && miles <= 0) || (months != null && months <= 0)) {
      setState(() => _error = 'Use a number above 0.');
      return;
    }
    final db = AppScope.of(context).db;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    await db.updateInterval(
      widget.interval.id,
      miles: miles,
      months: months,
      enabled: _enabled,
    );
    if (mounted) navigator.pop();
  }

  void _reset() {
    _miles.text = widget.interval.defaultMiles?.toString() ?? '';
    _months.text = widget.interval.defaultMonths?.toString() ?? '';
  }

  Future<void> _delete() async {
    final db = AppScope.of(context).db;
    final navigator = Navigator.of(context);
    final ok = await showDestructiveDialog(
      context,
      title: 'Remove ${widget.interval.serviceType}?',
      body: 'It leaves this car\'s schedule. Service records you logged '
          'are kept.',
      confirmLabel: 'Remove service',
    );
    if (!ok) return;
    await db.deleteInterval(widget.interval.id);
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview();
    return _SheetBody(
      children: [
        _title(widget.interval.serviceType),
        const SizedBox(height: 4),
        Text(
          'Due every so many miles or months, whichever comes first, counted '
          'from the last time it was done.',
          style: AppText.body,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                label: 'Miles',
                controller: _miles,
                hint: 'None',
                keyboardType: TextInputType.number,
                inputFormatters: _digits(6),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                label: 'Months',
                controller: _months,
                hint: 'None',
                keyboardType: TextInputType.number,
                inputFormatters: _digits(3),
                textInputAction: TextInputAction.done,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_isDefault)
          Text('Starting value, check your owner\'s manual.',
              style: AppText.caption),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_error!, style: AppText.fieldError),
          ),
        if (preview != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(preview, style: AppText.rowTitle),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: Text('Remind me', style: AppText.rowTitle)),
            Switch(
              value: _enabled,
              activeThumbColor: AppColors.onPrimary,
              activeTrackColor: AppColors.primary,
              onChanged: (v) => setState(() => _enabled = v),
            ),
          ],
        ),
        const SizedBox(height: 12),
        PrimaryButton(label: 'Save', large: true, onTap: _saving ? null : _save),
        const SizedBox(height: 8),
        if (!widget.interval.isCustom)
          _LinkRow(label: 'Reset to default', onTap: _reset)
        else
          _LinkRow(
            label: 'Remove from schedule',
            danger: true,
            onTap: _delete,
          ),
      ],
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap, this.danger = false});

  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => PressFeedback(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpace.minTap),
          alignment: Alignment.center,
          child: Text(
            label,
            style: danger
                ? AppText.link.copyWith(color: AppColors.dangerText)
                : AppText.link,
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
// Schedule: add your own service.
// ---------------------------------------------------------------------------

Future<void> showAddScheduleServiceSheet(
  BuildContext context,
  VehicleSummary vehicle,
) =>
    _sheet<void>(context, _AddScheduleServiceSheet(vehicle: vehicle));

class _AddScheduleServiceSheet extends StatefulWidget {
  const _AddScheduleServiceSheet({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  State<_AddScheduleServiceSheet> createState() =>
      _AddScheduleServiceSheetState();
}

class _AddScheduleServiceSheetState extends State<_AddScheduleServiceSheet> {
  final _name = TextEditingController();
  final _miles = TextEditingController();
  final _months = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _miles.dispose();
    _months.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final miles = _parse(_miles);
    final months = _parse(_months);
    final taken = widget.vehicle.intervals.any(
      (i) => i.serviceType.trim().toLowerCase() == name.toLowerCase(),
    );
    final error = name.isEmpty
        ? 'Enter the service.'
        : taken
            ? '$name is already on the schedule.'
            : (miles == null && months == null)
                ? 'Enter miles, months or both.'
                : ((miles ?? 1) <= 0 || (months ?? 1) <= 0)
                    ? 'Use a number above 0.'
                    : null;
    setState(() => _error = error);
    if (error != null) return;

    final db = AppScope.of(context).db;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await db.addCustomInterval(
        widget.vehicle.id,
        serviceType: name,
        miles: miles,
        months: months,
      );
      if (mounted) navigator.pop();
    } on Exception {
      // The database refused it, most likely the same name twice.
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not add it. Is $name already on the schedule?';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetBody(
      children: [
        _title('Add a service to the schedule'),
        const SizedBox(height: 4),
        Text(
          'Its reminder starts once you log it the first time.',
          style: AppText.body,
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Service',
          controller: _name,
          hint: 'For example Differential fluid',
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                label: 'Every miles',
                controller: _miles,
                hint: 'None',
                keyboardType: TextInputType.number,
                inputFormatters: _digits(6),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                label: 'Every months',
                controller: _months,
                hint: 'None',
                keyboardType: TextInputType.number,
                inputFormatters: _digits(3),
                textInputAction: TextInputAction.done,
              ),
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: AppText.fieldError),
          ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Add service',
          large: true,
          onTap: _saving ? null : _save,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// One off reminders.
// ---------------------------------------------------------------------------

Future<void> showAddReminderSheet(
  BuildContext context,
  VehicleSummary vehicle,
) =>
    _sheet<void>(context, _AddReminderSheet(vehicle: vehicle));

class _AddReminderSheet extends StatefulWidget {
  const _AddReminderSheet({required this.vehicle});

  final VehicleSummary vehicle;

  @override
  State<_AddReminderSheet> createState() => _AddReminderSheetState();
}

class _AddReminderSheetState extends State<_AddReminderSheet> {
  final _typed = TextEditingController();
  final _mileage = TextEditingController();
  String? _service;
  bool _serviceTyped = false;
  DateTime? _date;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _typed.dispose();
    _mileage.dispose();
    super.dispose();
  }

  Future<void> _pickService() async {
    final picked = await showPickerSheet<String>(
      context,
      title: 'Service',
      options: [for (final t in serviceTypes) PickerOption(t, t)],
      selected: _service,
      actionLabel: 'Not listed, type it',
      actionValue: '',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _error = null;
      if (picked.isEmpty) {
        _serviceTyped = true;
        _service = null;
      } else {
        _service = picked;
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 20),
    );
    if (picked != null && mounted) {
      setState(() {
        _date = picked;
        _error = null;
      });
    }
  }

  Future<void> _save() async {
    final service = _serviceTyped ? _typed.text.trim() : _service;
    final mileage = _parse(_mileage);
    final current = widget.vehicle.row.currentMileage;
    final error = (service == null || service.isEmpty)
        ? 'Pick or type a service.'
        : (_date == null && mileage == null)
            ? 'Set a date, a mileage or both.'
            : (mileage != null && mileage <= current)
                ? 'The mileage should be above the current '
                    '${formatMiles(current)}.'
                : null;
    setState(() => _error = error);
    if (error != null) return;

    final db = AppScope.of(context).db;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    await db.addReminder(
      widget.vehicle.id,
      serviceType: service!,
      dueDate: _date,
      dueMileage: mileage,
    );
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return _SheetBody(
      children: [
        _title('Add reminder'),
        const SizedBox(height: 4),
        Text(
          'A one time reminder for ${widget.vehicle.name}. Set a date, a '
          'mileage or both, whichever comes first.',
          style: AppText.body,
        ),
        const SizedBox(height: 16),
        if (_serviceTyped)
          AppTextField(
            label: 'Service',
            controller: _typed,
            hint: 'For example Registration',
            textCapitalization: TextCapitalization.sentences,
          )
        else
          PickerField(
            label: 'Service',
            placeholder: 'Pick a service',
            value: _service,
            onTap: _pickService,
          ),
        const SizedBox(height: 16),
        PickerField(
          label: 'Due date (optional)',
          placeholder: 'Pick a date',
          value: _date == null ? null : formatDate(_date!),
          onTap: _pickDate,
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Due mileage (optional)',
          controller: _mileage,
          hint: formatNumber(widget.vehicle.row.currentMileage + 5000),
          keyboardType: TextInputType.number,
          inputFormatters: _digits(7),
          textInputAction: TextInputAction.done,
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: AppText.fieldError),
          ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Save reminder',
          large: true,
          onTap: _saving ? null : _save,
        ),
      ],
    );
  }
}

Future<void> _customReminderMenu(BuildContext context, DueItem item) async {
  final db = AppScope.of(context).db;
  final messenger = ScaffoldMessenger.of(context);
  final choice = await _sheet<String>(
    context,
    SafeArea(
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
            child: _title(item.serviceType),
          ),
          Builder(
            builder: (sheet) => Column(
              children: [
                MenuRow(
                  label: 'Mark done',
                  onTap: () => Navigator.of(sheet).pop('done'),
                ),
                MenuRow(
                  label: 'Delete reminder',
                  destructive: true,
                  onTap: () => Navigator.of(sheet).pop('delete'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  switch (choice) {
    case 'done':
      await db.completeReminder(item.sourceId);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            // Swipe sideways to dismiss, as well as the default swipe down.
            dismissDirection: DismissDirection.horizontal,
            content: SwipeAway(
              child: Text('${item.serviceType} marked done.'),
            ),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => db.reopenReminder(item.sourceId),
            ),
          ),
        );
    case 'delete':
      await db.deleteReminder(item.sourceId);
  }
}
