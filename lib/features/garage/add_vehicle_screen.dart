import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../services/nhtsa_service.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/form_fields.dart';
import '../../ui/widgets/press_feedback.dart';
import '../specs/spec_actions.dart';
import 'garage_repository.dart';

/// Add a car, or edit one when [vehicle] is given. Make, model and trim come
/// from the catalog, with typed entry when the car is not in it.
class AddVehicleScreen extends StatefulWidget {
  const AddVehicleScreen({super.key, this.vehicle});

  final Vehicle? vehicle;

  static Route<void> route({Vehicle? vehicle}) => MaterialPageRoute<void>(
        builder: (_) => AddVehicleScreen(vehicle: vehicle),
      );

  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  static const List<String> drivetrains = ['FWD', 'RWD', 'AWD', '4WD'];

  final _form = GlobalKey<FormState>();
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _trim = TextEditingController();
  final _year = TextEditingController();
  final _nickname = TextEditingController();
  final _mileage = TextEditingController();
  final _paint = TextEditingController();
  final _vin = TextEditingController();

  List<CarMake> _makes = const [];
  List<CarModel> _models = const [];
  List<CarTrim> _trims = const [];
  int? _makeId;
  int? _modelId;
  int? _trimId;
  bool _makeTyped = false;
  bool _modelTyped = false;
  bool _trimTyped = false;
  String? _drivetrain;
  String? _makeError;
  String? _modelError;
  bool _loaded = false;
  bool _saving = false;

  bool get _editing => widget.vehicle != null;

  // Once a higher level is typed, the levels under it have no catalog list.
  bool get _modelIsTyped => _makeTyped || _modelTyped;
  bool get _trimIsTyped =>
      _modelIsTyped || _trimTyped || (_modelId != null && _trims.isEmpty);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _load(AppScope.of(context).db);
    }
  }

  @override
  void dispose() {
    for (final c in [_make, _model, _trim, _year, _nickname, _mileage, _paint, _vin]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load(AppDatabase db) async {
    final makes = await db.allMakes();
    final v = widget.vehicle;
    var models = const <CarModel>[];
    var trims = const <CarTrim>[];
    if (v != null) {
      if (v.makeId != null) models = await db.modelsForMake(v.makeId!);
      if (v.modelId != null) trims = await db.trimsForModel(v.modelId!);
    }
    if (!mounted) return;
    setState(() {
      _makes = makes;
      _models = models;
      _trims = trims;
      if (v != null) {
        _makeId = v.makeId;
        _modelId = v.modelId;
        _trimId = v.trimId;
        _makeTyped = v.makeId == null;
        _modelTyped = v.modelId == null;
        _trimTyped = v.trimId == null && v.customTrim != null;
        _make.text = v.customMake ?? '';
        _model.text = v.customModel ?? '';
        _trim.text = v.customTrim ?? '';
        _year.text = '${v.year}';
        _nickname.text = v.nickname;
        _mileage.text = '${v.currentMileage}';
        _paint.text = v.paintColor ?? '';
        _vin.text = v.vin ?? '';
        _drivetrain = v.drivetrain;
      }
    });
  }

  String? _makeLabel() {
    if (_makeId == null) return null;
    for (final m in _makes) {
      if (m.id == _makeId) return m.name;
    }
    return null;
  }

  String? _modelLabel() {
    for (final m in _models) {
      if (m.id == _modelId) return m.name;
    }
    return null;
  }

  String? _trimLabel() {
    for (final t in _trims) {
      if (t.id == _trimId) return t.name;
    }
    return null;
  }

  Future<void> _pickMake() async {
    final db = AppScope.of(context).db;
    final picked = await showPickerSheet<int>(
      context,
      title: 'Make',
      options: [for (final m in _makes) PickerOption(m.id, m.name)],
      selected: _makeId,
      actionLabel: 'My car is not listed',
      actionValue: -1,
    );
    if (picked == null || !mounted) return;
    if (picked == -1) {
      setState(() {
        _makeTyped = true;
        _makeId = _modelId = _trimId = null;
        _models = const [];
        _trims = const [];
        _makeError = null;
      });
      return;
    }
    final models = await db.modelsForMake(picked);
    if (!mounted) return;
    setState(() {
      _makeId = picked;
      _makeError = null;
      _modelId = _trimId = null;
      _models = models;
      _trims = const [];
    });
  }

  Future<void> _pickModel() async {
    final db = AppScope.of(context).db;
    final picked = await showPickerSheet<int>(
      context,
      title: 'Model',
      options: [for (final m in _models) PickerOption(m.id, m.name)],
      selected: _modelId,
      actionLabel: 'Model not listed, type it',
      actionValue: -1,
    );
    if (picked == null || !mounted) return;
    if (picked == -1) {
      setState(() {
        _modelTyped = true;
        _modelId = _trimId = null;
        _trims = const [];
        _modelError = null;
      });
      return;
    }
    final trims = await db.trimsForModel(picked);
    if (!mounted) return;
    setState(() {
      _modelId = picked;
      _modelError = null;
      _trimId = null;
      _trims = trims;
    });
  }

  Future<void> _pickTrim() async {
    final picked = await showPickerSheet<int>(
      context,
      title: 'Trim',
      options: [for (final t in _trims) PickerOption(t.id, t.name)],
      selected: _trimId,
      actionLabel: 'Trim not listed, type it',
      actionValue: -1,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (picked == -1) {
        _trimTyped = true;
        _trimId = null;
      } else {
        _trimId = picked;
      }
    });
  }

  Future<void> _pickDrivetrain() async {
    final picked = await showPickerSheet<String>(
      context,
      title: 'Drivetrain',
      options: [for (final d in drivetrains) PickerOption(d, d)],
      selected: _drivetrain,
      actionLabel: 'Not sure, leave blank',
      actionValue: '',
    );
    if (picked == null || !mounted) return;
    setState(() => _drivetrain = picked.isEmpty ? null : picked);
  }

  void _useCatalogAgain() {
    setState(() {
      _makeTyped = _modelTyped = _trimTyped = false;
      _make.clear();
      _model.clear();
      _trim.clear();
    });
  }

  String? _blankToNull(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _save() async {
    final formOk = _form.currentState!.validate();
    final makeMissing = _makeTyped ? false : _makeId == null;
    final modelMissing = _modelIsTyped ? false : _modelId == null;
    setState(() {
      _makeError = makeMissing ? 'Pick a make, or choose My car is not listed' : null;
      _modelError = modelMissing && !makeMissing ? 'Pick a model' : null;
    });
    if (!formOk || makeMissing || modelMissing) return;

    final scope = AppScope.of(context);
    final db = scope.db;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);

    final makeName = _makeTyped ? _blankToNull(_make) : _makeLabel();
    final modelName = _modelIsTyped ? _blankToNull(_model) : _modelLabel();
    final trimName = _trimIsTyped ? _blankToNull(_trim) : _trimLabel();
    final year = int.parse(_year.text.trim());
    final nickname = _blankToNull(_nickname) ??
        vehicleTitle(
          year: year,
          make: makeName,
          model: modelName,
          trim: trimName,
        );

    final fields = VehiclesCompanion(
      nickname: Value(nickname),
      year: Value(year),
      makeId: Value(_makeTyped ? null : _makeId),
      modelId: Value(_modelIsTyped ? null : _modelId),
      trimId: Value(_trimIsTyped ? null : _trimId),
      customMake: Value(_makeTyped ? makeName : null),
      customModel: Value(_modelIsTyped ? modelName : null),
      customTrim: Value(_trimIsTyped ? trimName : null),
      vin: Value(_blankToNull(_vin)?.toUpperCase()),
      drivetrain: Value(_drivetrain),
      paintColor: Value(_blankToNull(_paint)),
      currentMileage: Value(int.parse(_mileage.text.trim())),
    );

    final mileage = int.parse(_mileage.text.trim());
    if (_editing) {
      await db.updateVehicle(widget.vehicle!.id, fields);
      if (mileage != widget.vehicle!.currentMileage) {
        await db.recordMileage(widget.vehicle!.id, mileage);
      }
    } else {
      final id = await db.addVehicle(fields);
      await db.recordMileage(id, mileage);
      final vin = _blankToNull(_vin)?.toUpperCase();
      if (vin != null && NhtsaService.looksLikeVin(vin)) {
        // In the background: the specs appear on the Details tab, each marked
        // "From VIN". A failure (offline) leaves the Fill from VIN button.
        unawaited(fillVinSpecs(
          scope,
          vehicleId: id,
          vin: vin,
          year: year,
          make: makeName,
          model: modelName,
        ));
      }
    }
    if (mounted) navigator.pop();
  }

  String? _required(String? value, String what) =>
      (value == null || value.trim().isEmpty) ? 'Enter $what' : null;

  @override
  Widget build(BuildContext context) {
    final maxYear = DateTime.now().year + 1;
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
                child: Text(
                  _editing ? 'Edit car' : 'Add car',
                  style: AppText.detailTitle,
                ),
              ),
              const SizedBox(height: 20),
              if (_makeTyped)
                AppTextField(
                  label: 'Make',
                  controller: _make,
                  hint: 'For example Toyota',
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => _required(v, 'the make'),
                )
              else
                PickerField(
                  label: 'Make',
                  placeholder: 'Pick a make',
                  value: _makeLabel(),
                  errorText: _makeError,
                  onTap: _makes.isEmpty ? null : _pickMake,
                ),
              if (_makeTyped || _modelTyped || _trimTyped)
                Align(
                  alignment: Alignment.centerLeft,
                  child: PressFeedback(
                    onTap: _useCatalogAgain,
                    child: Container(
                      constraints:
                          const BoxConstraints(minHeight: AppSpace.minTap),
                      alignment: Alignment.centerLeft,
                      child: Text('Pick from the list instead', style: AppText.link),
                    ),
                  ),
                )
              else
                const SizedBox(height: 16),
              if (_modelIsTyped)
                AppTextField(
                  label: 'Model',
                  controller: _model,
                  hint: 'For example Corolla',
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => _required(v, 'the model'),
                )
              else
                PickerField(
                  label: 'Model',
                  placeholder: _makeId == null ? 'Pick a make first' : 'Pick a model',
                  value: _modelLabel(),
                  errorText: _modelError,
                  onTap: _makeId == null ? null : _pickModel,
                ),
              const SizedBox(height: 16),
              if (_trimIsTyped)
                AppTextField(
                  label: 'Trim (optional)',
                  controller: _trim,
                  hint: 'For example Sport',
                  textCapitalization: TextCapitalization.words,
                )
              else
                PickerField(
                  label: 'Trim (optional)',
                  placeholder:
                      _modelId == null ? 'Pick a model first' : 'Pick a trim',
                  value: _trimLabel(),
                  onTap: _modelId == null ? null : _pickTrim,
                ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Year',
                controller: _year,
                hint: '$maxYear',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                validator: (v) {
                  final year = int.tryParse(v?.trim() ?? '');
                  if (year == null) return 'Enter the model year';
                  if (year < 1950 || year > maxYear) {
                    return 'Enter a year from 1950 to $maxYear';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Name (optional)',
                controller: _nickname,
                hint: 'Leave blank to use the year, make and model',
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Current mileage',
                controller: _mileage,
                hint: '48250',
                helper: 'Entered by you. Update it any time.',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(7),
                ],
                validator: (v) =>
                    int.tryParse(v?.trim() ?? '') == null ? 'Enter the mileage' : null,
              ),
              const SizedBox(height: 16),
              PickerField(
                label: 'Drivetrain (optional)',
                placeholder: 'Pick one',
                value: _drivetrain,
                onTap: _pickDrivetrain,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Paint color (optional)',
                controller: _paint,
                hint: 'For example Sonic Gray',
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'VIN (optional)',
                controller: _vin,
                hint: '17 characters',
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  LengthLimitingTextInputFormatter(17),
                ],
                textInputAction: TextInputAction.done,
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return null;
                  if (t.length != 17) return 'A VIN has 17 characters';
                  if (RegExp('[IOQioq]').hasMatch(t)) {
                    return 'A VIN never has the letters I, O or Q';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: _editing ? 'Save changes' : 'Add car',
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
