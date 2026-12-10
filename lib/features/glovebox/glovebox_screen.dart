import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../data/receipt_storage.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/confirm_dialog.dart';
import '../../ui/widgets/form_fields.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/section_title.dart';
import '../garage/garage_models.dart';
import 'glovebox_tab.dart';

/// One tap titles for the usual papers.
const List<String> paperTitles = [
  'Registration',
  'Insurance card',
  'Title',
  'Inspection',
];

String _date(DateTime d) => DateFormat('MMM d, y', 'en_US').format(d);

/// "Expires Mar 3, 2027", "Expired Mar 3, 2025" or null without a date.
String? expiryText(DateTime? date, {DateTime? now}) {
  if (date == null) return null;
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  return date.isBefore(today)
      ? 'Expired ${_date(date)}'
      : 'Expires ${_date(date)}';
}

/// The papers, grouped by car.
class GloveboxScreen extends StatelessWidget {
  const GloveboxScreen({super.key, required this.external});

  final External external;

  @override
  Widget build(BuildContext context) {
    final garage = AppScope.of(context).garage;
    return ListenableBuilder(
      listenable: garage,
      builder: (context, _) {
        final data = garage.data;
        if (data == null) return const SizedBox.shrink();
        final cars = [...data.vehicles, ...data.sold];
        final groups = <(String, List<GloveboxItem>)>[
          for (final car in cars)
            (
              car.name,
              data.documents.where((d) => d.vehicleId == car.id).toList(),
            ),
          ('Other', data.documents.where((d) => d.vehicleId == null).toList()),
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screenSide,
            AppSpace.homeTop,
            AppSpace.screenSide,
            24,
          ),
          children: [
            Semantics(
              header: true,
              child: Text('Glovebox', style: AppText.screenTitle),
            ),
            const SizedBox(height: 2),
            Text(
              data.documents.isEmpty
                  ? 'Keep photos of your registration, insurance card and '
                        'other car papers here.'
                  : 'Locks when you leave this tab.',
              style: AppText.body,
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Add a paper',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AddPaperScreen(external: external),
                ),
              ),
            ),
            for (final (name, items) in groups)
              if (items.isNotEmpty) ...[
                SectionTitle(name),
                for (final item in items) _PaperRow(item: item),
              ],
          ],
        );
      },
    );
  }
}

class _PaperRow extends StatelessWidget {
  const _PaperRow({required this.item});

  final GloveboxItem item;

  @override
  Widget build(BuildContext context) {
    final expiry = expiryText(item.expiresOn);
    final expired = expiry != null && expiry.startsWith('Expired');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PressFeedback(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => PaperScreen(id: item.id)),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(
              color: AppColors.border,
              width: AppSpace.borderWidth,
            ),
            borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(item.filePath),
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  // Decoded small: a full page photo is not needed here.
                  cacheWidth: 168,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => SizedBox(
                    width: 56,
                    height: 56,
                    child: Icon(
                      Icons.description_outlined,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: AppText.rowTitle),
                    if (expiry != null)
                      Text(
                        expiry,
                        style: expired
                            ? AppText.caption.copyWith(
                                color: AppColors.dangerText,
                              )
                            : AppText.caption,
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// A new paper: which car, what it is, an optional expiry date, and a photo.
class AddPaperScreen extends StatefulWidget {
  const AddPaperScreen({super.key, required this.external});

  final External external;

  @override
  State<AddPaperScreen> createState() => _AddPaperScreenState();
}

class _AddPaperScreenState extends State<AddPaperScreen> {
  final _title = TextEditingController();
  int? _carId;
  bool _carChosen = false;
  DateTime? _expires;
  String? _photo;
  bool _saved = false;
  String? _error;
  ReceiptStorage? _storage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _storage = AppScope.of(context).gloveboxStorage;
    final cars = AppScope.of(context).garage.data?.vehicles ?? const [];
    if (!_carChosen && cars.isNotEmpty) _carId = cars.first.id;
  }

  @override
  void dispose() {
    // A photo taken and then abandoned is not kept.
    final photo = _photo;
    if (!_saved && photo != null) _storage?.deleteFiles([photo]);
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickCar(List<VehicleSummary> cars) async {
    // 0 stands for no particular car: null means the sheet was dismissed.
    final id = await showPickerSheet<int>(
      context,
      title: 'Which car?',
      selected: _carId ?? 0,
      options: [
        for (final c in cars) PickerOption(c.id, c.name),
        const PickerOption(0, 'No particular car'),
      ],
    );
    if (id == null || !mounted) return;
    setState(() {
      _carChosen = true;
      _carId = id == 0 ? null : id;
    });
  }

  Future<void> _addPhoto(ReceiptSource source) async {
    final storage = _storage!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await widget.external(() => storage.pickAndSave(source));
      if (path == null) return;
      final old = _photo;
      if (!mounted) {
        await storage.deleteFiles([path]);
        return;
      }
      setState(() {
        _photo = path;
        _error = null;
      });
      if (old != null) await storage.deleteFiles([old]);
    } catch (e) {
      debugPrint('CarVitals: adding a paper photo failed: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('That photo could not be added.')),
      );
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      useRootNavigator: false,
      initialDate: _expires ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 30),
    );
    if (picked != null && mounted) setState(() => _expires = picked);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final photo = _photo;
    if (title.isEmpty || photo == null) {
      setState(
        () => _error = title.isEmpty
            ? 'Give the paper a name.'
            : 'Take or choose a photo of it.',
      );
      return;
    }
    final navigator = Navigator.of(context);
    _saved = true;
    await AppScope.of(context).db.addGloveboxItem(
      vehicleId: _carId,
      title: title,
      filePath: photo,
      expiresOn: _expires,
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final cars = AppScope.of(context).garage.data?.vehicles ?? const [];
    final car = cars.where((c) => c.id == _carId).firstOrNull;
    return ColoredBox(
      color: AppColors.background,
      // A short form, built whole so nothing is lost when scrolled away.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screenSide,
          AppSpace.homeTop,
          AppSpace.screenSide,
          24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
              child: Text('Add a paper', style: AppText.detailTitle),
            ),
            const SizedBox(height: 16),
            PickerField(
              label: 'Car',
              placeholder: 'No particular car',
              value: car?.name,
              onTap: () => _pickCar(cars),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Name',
              controller: _title,
              hint: 'For example Insurance card, back',
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in paperTitles)
                  SoftButton(label: t, onTap: () => _title.text = t),
              ],
            ),
            const SizedBox(height: 12),
            PickerField(
              label: 'Expires (optional)',
              placeholder: 'No expiry date',
              value: _expires == null ? null : _date(_expires!),
              onTap: _pickDate,
            ),
            const SizedBox(height: 16),
            if (_photo != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
                child: Image.file(
                  File(_photo!),
                  height: 200,
                  fit: BoxFit.cover,
                  cacheHeight: 600,
                  semanticLabel: 'Photo of the paper',
                  errorBuilder: (_, _, _) =>
                      Text('Photo added', style: AppText.body),
                ),
              ),
              const SizedBox(height: 10),
            ],
            OutlineButton(
              label: 'Take a photo',
              onTap: () => _addPhoto(ReceiptSource.camera),
            ),
            const SizedBox(height: 8),
            OutlineButton(
              label: 'Upload from gallery',
              onTap: () => _addPhoto(ReceiptSource.gallery),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Text(
                _error!,
                style: AppText.caption.copyWith(color: AppColors.dangerText),
              ),
              const SizedBox(height: 8),
            ],
            PrimaryButton(label: 'Save', onTap: _save),
          ],
        ),
      ),
    );
  }
}

/// One paper, with pinch to zoom.
class PaperScreen extends StatelessWidget {
  const PaperScreen({super.key, required this.id});

  final int id;

  Future<void> _delete(BuildContext context, GloveboxItem item) async {
    final scope = AppScope.of(context);
    final navigator = Navigator.of(context);
    final confirmed = await showDestructiveDialog(
      context,
      title: 'Delete ${item.title}?',
      body: 'The photo is removed from the Glovebox. It cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed) return;
    navigator.pop();
    await scope.db.deleteGloveboxItem(item.id);
    await scope.gloveboxStorage.deleteFiles([item.filePath]);
  }

  Future<void> _changeDate(BuildContext context, GloveboxItem item) async {
    final db = AppScope.of(context).db;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      useRootNavigator: false,
      initialDate: item.expiresOn ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 30),
    );
    if (picked != null) await db.setGloveboxExpiry(item.id, picked);
  }

  @override
  Widget build(BuildContext context) {
    final garage = AppScope.of(context).garage;
    return ListenableBuilder(
      listenable: garage,
      builder: (context, _) {
        final item = garage.data?.documents
            .where((d) => d.id == id)
            .firstOrNull;
        if (item == null) return const SizedBox.shrink();
        Widget action(String label, VoidCallback onTap, [Color? color]) =>
            PressFeedback(
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: AppSpace.minTap),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: AppText.link.copyWith(
                    color: color ?? AppColors.onPrimary,
                  ),
                ),
              ),
            );
        return ColoredBox(
          color: AppColors.viewerBackground,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.screenSide,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    action('Close', () => Navigator.of(context).maybePop()),
                    action(
                      expiryText(item.expiresOn) ?? 'Add expiry date',
                      () => _changeDate(context, item),
                    ),
                    action(
                      'Delete',
                      () => _delete(context, item),
                      AppColors.dangerBg,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Center(
                    child: Image.file(
                      File(item.filePath),
                      fit: BoxFit.contain,
                      semanticLabel: item.title,
                      errorBuilder: (_, _, _) => Text(
                        'This photo could not be opened.',
                        style: AppText.body.copyWith(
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
      },
    );
  }
}
