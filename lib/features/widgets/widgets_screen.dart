import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../features/garage/garage_models.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../widgets_home/home_widgets.dart';
import '../../widgets_home/widget_catalog.dart';
import '../../widgets_home/widget_data.dart';
import '../../widgets_home/widget_look.dart';

/// Home screen widgets: the ones placed on the home screen, each with an
/// Edit, and a way to design and add a new one.
class WidgetsScreen extends StatelessWidget {
  const WidgetsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const WidgetsScreen());

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final service = scope.homeWidgets;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([service, scope.garage]),
          builder: (context, _) {
            final placed = service.placed;
            return ListView(
              padding: const EdgeInsets.fromLTRB(AppSpace.screenSide, AppSpace.detailTop, AppSpace.screenSide, 32),
              children: [
                _BackLink(label: 'Back to Settings'),
                Semantics(header: true, child: Text('Home screen widgets', style: AppText.detailTitle)),
                const SizedBox(height: 6),
                Text(
                  'To add one, long press your home screen, tap Widgets and pick CarVitals. '
                  'Or design one here and tap Add to home screen. You can change any widget later.',
                  style: AppText.body,
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Design a new widget',
                  onTap: () => Navigator.of(context).push(WidgetEditorScreen.route()),
                ),
                const _Label('On your home screen'),
                if (placed.isEmpty)
                  Text('No CarVitals widgets on your home screen yet.', style: AppText.body)
                else
                  for (final w in placed) ...[
                    _PlacedRow(widgetId: w.id),
                    const SizedBox(height: 10),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PlacedRow extends StatelessWidget {
  const _PlacedRow({required this.widgetId});

  final int widgetId;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final c = scope.homeWidgets.configFor(widgetId);
    if (c == null) return const SizedBox.shrink();
    final v = scope.homeWidgets.vehicleFor(c);
    final kind = c.widgetKind;
    return Semantics(
      button: true,
      label: 'Edit ${kind.name}',
      child: PressFeedback(
        onTap: () => Navigator.of(context).push(WidgetEditorScreen.route(widgetId: widgetId)),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 120,
                height: 70,
                child: v == null
                    ? null
                    : FittedBox(
                        child: Builder(builder: (context) {
                          final look = c.look(ui.PlatformDispatcher.instance.platformBrightness);
                          return kind.build(
                            WidgetData.from(
                              v,
                              mapPath: scope.homeWidgets.mapFor(v.id, look.dark),
                            ),
                            look,
                          );
                        }),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(kind.name, style: AppText.rowTitle),
                    Text(
                      '${kind.size} · ${v?.shortName ?? 'No car'} · ${c.style.label}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              Text('Edit', style: AppText.link),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackLink extends StatelessWidget {
  const _BackLink({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => PressFeedback(
    onTap: () => Navigator.of(context).maybePop(),
    child: Container(
      constraints: const BoxConstraints(minHeight: AppSpace.minTap),
      alignment: Alignment.centerLeft,
      child: Text(label, style: AppText.link),
    ),
  );
}

/// Pick a design, car and look, see it over a sample wallpaper, then save it
/// to a placed widget or add it to the home screen.
class WidgetEditorScreen extends StatefulWidget {
  const WidgetEditorScreen({super.key, this.widgetId, this.fromLauncher = false});

  /// The placed widget being changed, or null for a new one.
  final int? widgetId;

  /// Opened by placing or reconfiguring a widget: Save goes back home.
  final bool fromLauncher;

  static Route<void> route({int? widgetId, bool fromLauncher = false}) =>
      MaterialPageRoute<void>(
        builder: (_) => WidgetEditorScreen(widgetId: widgetId, fromLauncher: fromLauncher),
      );

  @override
  State<WidgetEditorScreen> createState() => _WidgetEditorScreenState();
}

class _WidgetEditorScreenState extends State<WidgetEditorScreen> {
  HomeWidgetConfig? _c;
  int _wall = 0;
  bool _busy = false;

  // A busy backdrop on purpose, so the see through styles can be judged.
  static const _wallpapers = WidgetColors.wallpapers;

  String? get _size {
    final id = widget.widgetId;
    if (id == null) return null;
    final scope = AppScope.of(context);
    return scope.homeWidgets.placed.where((w) => w.id == id).firstOrNull?.size;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    final id = widget.widgetId;
    final service = AppScope.of(context).homeWidgets;
    final saved = id == null ? null : service.configFor(id);
    final size = _size;
    _c = saved ??
        HomeWidgetConfig(
          kind: size == null ? widgetKinds.first.id : HomeWidgetService.defaultKindFor(size).id,
          style: WidgetCardStyle.translucent,
        );
  }

  Future<void> _save() async {
    final c = _c!;
    final id = widget.widgetId;
    final scope = AppScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    if (id != null) {
      await scope.homeWidgets.save(id, c);
      if (!mounted) return;
      if (widget.fromLauncher) {
        await scope.homeWidgetBridge.toBackground();
      }
      navigator.pop();
      return;
    }
    final ok = await scope.homeWidgets.pin(c);
    if (!mounted) return;
    setState(() => _busy = false);
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          ok
              ? 'Pick where it goes on the next screen. You can change it later here.'
              : 'Your home screen cannot add it from here. Long press the home screen, tap Widgets and pick CarVitals, ${c.widgetKind.size}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final c = _c!;
    final size = _size;
    final kinds = size == null ? widgetKinds : HomeWidgetService.kindsOfSize(size);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: scope.garage,
          builder: (context, _) {
            final cars = scope.garage.data?.vehicles ?? const <VehicleSummary>[];
            final v = scope.homeWidgets.vehicleFor(c);
            final look = c.look(ui.PlatformDispatcher.instance.platformBrightness);
            final hasOpacity = c.style == WidgetCardStyle.translucent || c.style == WidgetCardStyle.liquid;
            return ListView(
              padding: const EdgeInsets.fromLTRB(AppSpace.screenSide, AppSpace.detailTop, AppSpace.screenSide, 32),
              children: [
                _BackLink(label: widget.fromLauncher ? 'Close' : 'Back'),
                Semantics(
                  header: true,
                  child: Text(widget.widgetId == null ? 'New widget' : 'Edit widget', style: AppText.detailTitle),
                ),
                const SizedBox(height: 6),
                Text(
                  'Frosted and Liquid glass are drawn imitations: Android widgets cannot blur what is behind them.',
                  style: AppText.body,
                ),
                const SizedBox(height: 16),
                if (v == null)
                  Text('Add a car first.', style: AppText.body)
                else ...[
                  RepaintBoundary(
                    child: Container(
                      height: 300,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: _wallpapers[_wall],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        child: c.widgetKind.build(
                          WidgetData.from(v, mapPath: AppScope.of(context).homeWidgets.mapFor(v.id, look.dark)),
                          look,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: _busy
                        ? 'Saving'
                        : widget.widgetId == null
                            ? 'Add to home screen'
                            : 'Save',
                    onTap: _busy ? null : _save,
                  ),
                  const _Label('Widget'),
                  _Chips<WidgetKind>(
                    values: kinds,
                    label: (k) => size == null ? '${k.name} ${k.size}' : k.name,
                    selected: c.widgetKind,
                    onPick: (k) => setState(() => _c = c.copyWith(kind: k.id)),
                  ),
                  if (cars.length > 1) ...[
                    const _Label('Car'),
                    _Chips<int>(
                      values: [for (final car in cars) car.id],
                      label: (id) => cars.firstWhere((car) => car.id == id).shortName,
                      selected: v.id,
                      onPick: (id) => setState(() => _c = c.copyWith(vehicleId: id)),
                    ),
                  ],
                  const _Label('Style'),
                  _Chips<WidgetCardStyle>(
                    values: WidgetCardStyle.values,
                    label: (s) => s.label,
                    selected: c.style,
                    onPick: (s) => setState(() => _c = c.copyWith(style: s)),
                  ),
                  const _Label('Color'),
                  _Swatches(
                    selected: c.tint,
                    onPick: (t) => setState(
                      () => _c = t == null ? c.copyWith(clearTint: true) : c.copyWith(tint: t),
                    ),
                  ),
                  const _Label('Theme'),
                  _Chips<ThemeMode>(
                    values: const [ThemeMode.system, ThemeMode.dark, ThemeMode.light],
                    label: (m) => switch (m) {
                      ThemeMode.system => 'Follow phone',
                      ThemeMode.dark => 'Dark',
                      ThemeMode.light => 'Light',
                    },
                    selected: c.theme,
                    onPick: (m) => setState(() => _c = c.copyWith(theme: m)),
                  ),
                  if (hasOpacity) ...[
                    _Label('Opacity ${(look.fill * 100).round()}%'),
                    Slider(
                      value: look.fill,
                      min: c.style == WidgetCardStyle.liquid ? 0.12 : 0.55,
                      max: c.style == WidgetCardStyle.liquid ? 0.30 : 0.85,
                      onChanged: (x) => setState(() => _c = c.copyWith(opacity: x)),
                    ),
                  ],
                  const _Label('Corner radius'),
                  _Chips<double>(
                    values: const [20, 28, 36],
                    label: (r) => r.round().toString(),
                    selected: c.radius,
                    onPick: (r) => setState(() => _c = c.copyWith(radius: r)),
                  ),
                  const _Label('Sample wallpaper'),
                  _Chips<int>(
                    values: const [0, 1, 2],
                    label: (i) => 'Wallpaper ${i + 1}',
                    selected: _wall,
                    onPick: (i) => setState(() => _wall = i),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The Stone colors as card colors, or "Auto" for none.
class _Swatches extends StatelessWidget {
  const _Swatches({required this.selected, required this.onPick});

  final Color? selected;
  final ValueChanged<Color?> onPick;

  static const _colors = StoneColors.swatches;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      _dot(context, 'Theme', null, selected == null),
      for (final (name, c) in _colors) _dot(context, name, c, selected == c),
    ],
  );

  Widget _dot(BuildContext context, String name, Color? c, bool on) {
    return Semantics(
      label: name,
      selected: on,
      button: true,
      child: PressFeedback(
        onTap: () => onPick(c),
        child: Container(
          width: AppSpace.minTap,
          height: AppSpace.minTap,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c ?? AppColors.surface,
            border: Border.all(
              color: on ? AppColors.primary : AppColors.border,
              width: on ? 3 : AppSpace.borderWidth,
            ),
          ),
          child: c == null
              ? Text('Auto', style: AppText.caption.copyWith(fontSize: 10))
              : null,
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 8),
    child: Text(text, style: AppText.caption),
  );
}

class _Chips<T> extends StatelessWidget {
  const _Chips({
    required this.values,
    required this.label,
    required this.selected,
    required this.onPick,
  });

  final List<T> values;
  final String Function(T) label;
  final T selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final v in values)
        PressFeedback(
          onTap: () => onPick(v),
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSpace.minTap),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: v == selected ? AppColors.primary : AppColors.surface,
              border: Border.all(color: v == selected ? AppColors.primary : AppColors.border),
              borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
            ),
            child: Text(
              label(v),
              style: AppText.rowValue.copyWith(
                color: v == selected ? AppColors.onPrimary : null,
              ),
            ),
          ),
        ),
    ],
  );
}
