import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../services/car_photo.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../garage/garage_models.dart';

/// Add or replace a car's own photo: pick, crop, remove the background on the
/// phone, preview, save (DESIGN.md, "Car photo and cutout").
class CarPhotoScreen extends StatefulWidget {
  const CarPhotoScreen({super.key, required this.vehicleId});

  final int vehicleId;

  static Route<void> route(int vehicleId) => MaterialPageRoute<void>(
    builder: (_) => CarPhotoScreen(vehicleId: vehicleId),
  );

  @override
  State<CarPhotoScreen> createState() => _CarPhotoScreenState();
}

enum _Stage { choose, working, preview }

class _CarPhotoScreenState extends State<CarPhotoScreen> {
  _Stage _stage = _Stage.choose;
  String _status = '';
  String? _cropped;
  String? _cutout;
  bool _useCutout = true;
  String? _message;
  bool _saving = false;

  CarPhotoService get _photos => AppScope.of(context).carPhotos;

  Future<void> _start(CarPhotoSource source) async {
    final photos = _photos;
    final title = 'Crop to the car';
    final picked = await photos.pick(source);
    if (picked == null || !mounted) return;
    final cropped = await photos.crop(picked, title: title);
    if (cropped == null || !mounted) return;
    setState(() {
      _stage = _Stage.working;
      _status = 'Looking for the car';
      _cropped = cropped;
      _cutout = null;
      _message = null;
      _useCutout = true;
    });
    String? cutout;
    String? message;
    if (await photos.alreadyCutout(cropped)) {
      cutout = cropped; // A see through PNG: nothing to remove.
    } else {
      final out = await photos.newPath(widget.vehicleId, 'cutout_tmp', 'png');
      final error = await photos.cutout(cropped, out);
      if (error == null) {
        cutout = out;
      } else {
        message = error;
      }
    }
    if (!mounted) return;
    setState(() {
      _stage = _Stage.preview;
      _cutout = cutout;
      _useCutout = cutout != null;
      _message = message;
    });
  }

  Future<void> _save(VehicleSummary v) async {
    final cropped = _cropped;
    if (cropped == null || _saving) return;
    setState(() => _saving = true);
    final scope = AppScope.of(context);
    final photos = scope.carPhotos;
    final cutoutSource = _useCutout ? _cutout : null;
    final original = await photos.keep(widget.vehicleId, 'original', cropped);
    final cutoutFinal = cutoutSource == null
        ? null
        : await photos.keep(widget.vehicleId, 'cutout', cutoutSource);
    final widgetPath = await photos.newPath(widget.vehicleId, 'widget', 'png');
    final error = await photos.shrink(
      cutoutSource ?? cropped,
      widgetPath,
      maxSide: 600,
    );
    if (error != null) {
      await photos.deleteFiles([original, ?cutoutFinal]);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _message = error;
      });
      return;
    }
    final old = [
      ?v.row.photoOriginalPath,
      ?v.row.photoCutoutPath,
      ?v.row.photoWidgetPath,
    ];
    await scope.db.setCarPhoto(
      widget.vehicleId,
      original: original,
      cutout: cutoutFinal,
      widget: widgetPath,
    );
    await photos.deleteFiles([
      ...old,
      if (_cutout != null && _cutout != cropped) _cutout!,
    ]);
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _remove(VehicleSummary v) async {
    final scope = AppScope.of(context);
    final old = [
      ?v.row.photoOriginalPath,
      ?v.row.photoCutoutPath,
      ?v.row.photoWidgetPath,
    ];
    await scope.db.clearCarPhoto(widget.vehicleId);
    await scope.carPhotos.deleteFiles(old);
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: scope.garage,
          builder: (context, _) {
            final v = scope.garage.data?.vehicleById(widget.vehicleId);
            if (v == null) return const SizedBox.shrink();
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screenSide,
                AppSpace.detailTop,
                AppSpace.screenSide,
                32,
              ),
              children: [
                PressFeedback(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: AppSpace.minTap),
                    alignment: Alignment.centerLeft,
                    child: Text('Back to ${v.shortName}', style: AppText.link),
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text('Car photo', style: AppText.detailTitle),
                ),
                const SizedBox(height: 14),
                if (_stage == _Stage.choose) ..._choose(v),
                if (_stage == _Stage.working) ..._working(),
                if (_stage == _Stage.preview) ..._preview(v),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _choose(VehicleSummary v) {
    final hasPhoto = v.row.photoWidgetPath != null;
    return [
      if (hasPhoto) ...[
        _PhotoBox(path: v.row.photoCutoutPath ?? v.row.photoOriginalPath, cutout: v.row.photoCutoutPath != null),
        const SizedBox(height: 14),
      ],
      Text(
        'Your own car shows on its card and in the home screen widgets. '
        'The background is removed on this phone, so the photo never leaves it.',
        style: AppText.body,
      ),
      const SizedBox(height: 10),
      Text(
        'Best results: a side or three quarter view, the whole car in the frame, '
        'landscape, a plain background and good light. Dark cars in dim light cut out poorly.',
        style: AppText.body,
      ),
      const SizedBox(height: 18),
      PrimaryButton(label: 'Take a photo', onTap: () => _start(CarPhotoSource.camera)),
      const SizedBox(height: 10),
      OutlineButton(label: 'Choose from gallery', onTap: () => _start(CarPhotoSource.gallery)),
      if (hasPhoto) ...[
        const SizedBox(height: 10),
        DangerButton(label: 'Remove photo', onTap: () => _remove(v)),
      ],
    ];
  }

  List<Widget> _working() => [
    const SizedBox(height: 40),
    const Center(child: CircularProgressIndicator()),
    const SizedBox(height: 16),
    Center(child: Text(_status, style: AppText.body)),
  ];

  List<Widget> _preview(VehicleSummary v) {
    final showCutout = _useCutout && _cutout != null;
    return [
      _PhotoBox(path: showCutout ? _cutout : _cropped, cutout: showCutout),
      const SizedBox(height: 12),
      if (_message != null) ...[
        Text(_message!, style: AppText.body.copyWith(color: AppColors.dangerText)),
        const SizedBox(height: 12),
      ],
      Text(
        showCutout
            ? 'Background removed. Check the edges, then save.'
            : 'The whole photo will be used, in a rounded rectangle.',
        style: AppText.body,
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        label: _saving ? 'Saving' : 'Save photo',
        onTap: _saving ? null : () => _save(v),
      ),
      const SizedBox(height: 10),
      if (_cutout != null)
        OutlineButton(
          label: _useCutout ? 'Use without cutout' : 'Use the cutout',
          onTap: () => setState(() => _useCutout = !_useCutout),
        ),
      if (_cutout != null) const SizedBox(height: 10),
      OutlineButton(
        label: 'Try again',
        onTap: () => setState(() {
          _stage = _Stage.choose;
          _message = null;
        }),
      ),
    ];
  }
}

/// The picture on a card, the way it will look on the car's card and widgets.
class _PhotoBox extends StatelessWidget {
  const _PhotoBox({required this.path, required this.cutout});

  final String? path;
  final bool cutout;

  @override
  Widget build(BuildContext context) {
    final p = path;
    return RepaintBoundary(
      child: Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border, width: AppSpace.borderWidth),
          borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
        ),
        clipBehavior: Clip.antiAlias,
        padding: cutout ? const EdgeInsets.all(12) : EdgeInsets.zero,
        child: p == null
            ? const SizedBox.shrink()
            : Image.file(
                File(p),
                fit: cutout ? BoxFit.contain : BoxFit.cover,
                cacheWidth: 900,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
      ),
    );
  }
}
