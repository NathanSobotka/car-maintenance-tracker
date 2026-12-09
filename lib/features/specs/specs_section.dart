import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../logic/spec_fields.dart';
import '../../services/epa_service.dart';
import '../../services/nhtsa_service.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/form_fields.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/section_title.dart';
import '../garage/garage_models.dart';
import 'spec_actions.dart';

void _say(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// The specs on the Details tab: grouped, each value with where it came from
/// and a tick the owner sets after checking it against the manual. Two buttons
/// fill what a service can know (VIN and EPA). The rest, such as oil type and
/// tire size, are typed in, because no free source is reliable for them.
class SpecsSection extends StatefulWidget {
  const SpecsSection({super.key, required this.vehicle});

  final VehicleSummary vehicle;

  @override
  State<SpecsSection> createState() => _SpecsSectionState();
}

class _SpecsSectionState extends State<SpecsSection> {
  bool _busy = false;

  Future<void> _run(Future<String> Function(AppScope scope) job) async {
    if (_busy) return;
    final scope = AppScope.of(context);
    setState(() => _busy = true);
    final message = await job(scope);
    if (!mounted) return;
    setState(() => _busy = false);
    _say(context, message);
  }

  Future<void> _epa() async {
    if (_busy) return;
    final scope = AppScope.of(context);
    final v = widget.vehicle;
    setState(() => _busy = true);
    try {
      final options = await epaOptionsFor(scope, v);
      if (!mounted) return;
      setState(() => _busy = false);
      if (options.isEmpty) {
        _say(
          context,
          v.make == null || v.model == null
              ? 'Fuel economy is found by make and model. Edit the car and pick them.'
              : 'The EPA does not list a ${v.row.year} ${v.make} ${v.model}.',
        );
        return;
      }
      final chosen = await showPickerSheet<EpaOption>(
        context,
        title: 'Which one is yours?',
        options: [for (final o in options) PickerOption(o, o.label)],
      );
      if (chosen == null || !mounted) return;
      setState(() => _busy = true);
      final message = await saveEpaChoice(scope, v, chosen);
      if (!mounted) return;
      setState(() => _busy = false);
      _say(context, message);
    } on LookupException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _say(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.vehicle;
    final byKey = {for (final s in v.specs) s.specKey: s};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle('Specs', padding: const EdgeInsets.only(top: 24, bottom: 6)),
        Text(
          'Each value says where it came from. Tap one to type it or to mark '
          'it checked against your owner’s manual.',
          style: AppText.body,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SoftButton(
              label: _busy ? 'Looking up…' : 'Fill from VIN',
              onTap: _busy ? null : () => _run((s) => fillFromVin(s, v)),
            ),
            SoftButton(
              label: 'Fuel economy (EPA)',
              onTap: _busy ? null : _epa,
            ),
          ],
        ),
        for (final group in SpecGroup.values) ...[
          SectionTitle(group.label),
          _GroupCard(
            vehicle: v,
            fields: [
              for (final f in SpecField.values)
                if (f.group == group) f,
            ],
            specs: byKey,
          ),
        ],
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.vehicle,
    required this.fields,
    required this.specs,
  });

  final VehicleSummary vehicle;
  final List<SpecField> fields;
  final Map<String, VehicleSpec> specs;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: AppSpace.borderWidth),
        borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
      ),
      child: Column(
        children: [
          for (var i = 0; i < fields.length; i++)
            _SpecRow(
              field: fields[i],
              spec: specs[fields[i].name],
              last: i == fields.length - 1,
              onTap: () => showSpecSheet(context, vehicle, fields[i], specs[fields[i].name]),
            ),
        ],
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({
    required this.field,
    required this.spec,
    required this.last,
    required this.onTap,
  });

  final SpecField field;
  final VehicleSpec? spec;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = spec;
    final source = s == null ? null : SpecSource.fromKey(s.source).label;
    return PressFeedback(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: AppSpace.minTap),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(
                  bottom: BorderSide(
                    color: AppColors.border,
                    width: AppSpace.borderWidth,
                  ),
                ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(field.label, style: AppText.caption),
                  const SizedBox(height: 2),
                  Text(
                    s?.value ?? 'Not set, tap to add',
                    style: s == null ? AppText.caption : AppText.rowValue,
                  ),
                  if (source != null)
                    Text(
                      s!.verified ? '$source, checked' : source,
                      style: AppText.captionSmall,
                    ),
                ],
              ),
            ),
            if (s != null && s.verified)
              Icon(Icons.check_circle, size: 20, color: AppColors.successText),
          ],
        ),
      ),
    );
  }
}

/// Type, change, remove or tick one spec.
Future<void> showSpecSheet(
  BuildContext context,
  VehicleSummary vehicle,
  SpecField field,
  VehicleSpec? spec,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpace.heroRadius)),
    ),
    builder: (_) => _SpecSheet(vehicle: vehicle, field: field, spec: spec),
  );
}

class _SpecSheet extends StatefulWidget {
  const _SpecSheet({required this.vehicle, required this.field, required this.spec});

  final VehicleSummary vehicle;
  final SpecField field;
  final VehicleSpec? spec;

  @override
  State<_SpecSheet> createState() => _SpecSheetState();
}

class _SpecSheetState extends State<_SpecSheet> {
  late final TextEditingController _value =
      TextEditingController(text: widget.spec?.value ?? '');
  late bool _checked = widget.spec?.verified ?? false;
  bool _saving = false;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final db = AppScope.of(context).db;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    final old = widget.spec;
    final text = _value.text.trim();
    if (old != null && text == old.value) {
      // Only the tick changed.
      await db.setSpecVerified(old.id, _checked);
    } else {
      await db.saveUserSpec(widget.vehicle.id, widget.field.name, text);
      if (_checked && text.isNotEmpty) {
        final saved = (await db.allSpecs()).where(
          (s) => s.vehicleId == widget.vehicle.id && s.specKey == widget.field.name,
        );
        if (saved.isNotEmpty) await db.setSpecVerified(saved.first.id, true);
      }
    }
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final from = spec == null ? null : SpecSource.fromKey(spec.source);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpace.screenSide, 0, AppSpace.screenSide, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(widget.field.label, style: AppText.sectionTitle),
              ),
              const SizedBox(height: 4),
              Text(
                from == null
                    ? 'Type it from your owner’s manual or the part itself.'
                    : 'Now: ${from.label}. Changing it makes it "You added it".',
                style: AppText.body,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: widget.field.label,
                controller: _value,
                hint: widget.field.hint,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 80,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text('Checked against my manual', style: AppText.body),
                  ),
                  Switch(
                    value: _checked,
                    onChanged: (v) => setState(() => _checked = v),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              PrimaryButton(label: 'Save', onTap: _saving ? null : _save),
              if (spec != null) ...[
                const SizedBox(height: 10),
                OutlineButton(
                  label: 'Remove',
                  onTap: _saving
                      ? null
                      : () async {
                          final db = AppScope.of(context).db;
                          final navigator = Navigator.of(context);
                          await db.deleteSpec(spec.id);
                          navigator.pop();
                        },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
