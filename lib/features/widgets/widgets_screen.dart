import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../widgets_home/widget_catalog.dart';
import '../../widgets_home/widget_data.dart';
import '../../widgets_home/widget_look.dart';

/// Home screen widgets: pick a car and a look, and see the widget over a
/// sample wallpaper. Adding it to the home screen comes with the Android
/// widget bridge.
class WidgetsScreen extends StatefulWidget {
  const WidgetsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const WidgetsScreen());

  @override
  State<WidgetsScreen> createState() => _WidgetsScreenState();
}

class _WidgetsScreenState extends State<WidgetsScreen> {
  int _car = 0;
  WidgetKind _kind = widgetKinds.first;
  WidgetLook _look = const WidgetLook(style: WidgetCardStyle.translucent);

  // A busy backdrop on purpose, so the see through styles can be judged.
  static const _wallpapers = [
    [Color(0xFFF59E0B), Color(0xFFEC4899)],
    [Color(0xFF22D3EE), Color(0xFF3B2F5C)],
    [Color(0xFF84CC16), Color(0xFF14532D)],
  ];
  int _wall = 0;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: scope.garage,
          builder: (context, _) {
            final cars = scope.garage.data?.vehicles ?? const [];
            final v = cars.isEmpty ? null : cars[_car.clamp(0, cars.length - 1)];
            final hasOpacity = _look.style == WidgetCardStyle.translucent ||
                _look.style == WidgetCardStyle.liquid;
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
                    child: Text('Back to Settings', style: AppText.link),
                  ),
                ),
                Semantics(header: true, child: Text('Home screen widgets', style: AppText.detailTitle)),
                const SizedBox(height: 6),
                Text(
                  'Pick a look and see the widget over a sample wallpaper. '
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
                        child: _kind.build(WidgetData.from(v), _look),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (cars.length > 1) ...[
                    const _Label('Car'),
                    _Chips<int>(
                      values: [for (var i = 0; i < cars.length; i++) i],
                      label: (i) => cars[i].shortName,
                      selected: _car,
                      onPick: (i) => setState(() => _car = i),
                    ),
                  ],
                  const _Label('Widget'),
                  _Chips<WidgetKind>(
                    values: widgetKinds,
                    label: (k) => '${k.name} ${k.size}',
                    selected: _kind,
                    onPick: (k) => setState(() => _kind = k),
                  ),
                  const _Label('Style'),
                  _Chips<WidgetCardStyle>(
                    values: WidgetCardStyle.values,
                    label: (s) => s.label,
                    selected: _look.style,
                    onPick: (s) => setState(() => _look = _look.copyWith(style: s)),
                  ),
                  const _Label('Color'),
                  _Swatches(
                    selected: _look.tint,
                    onPick: (c) => setState(
                      () => _look = c == null
                          ? _look.copyWith(clearTint: true)
                          : _look.copyWith(tint: c),
                    ),
                  ),
                  const _Label('Theme'),
                  _Chips<bool>(
                    values: const [true, false],
                    label: (d) => d ? 'Dark' : 'Light',
                    selected: _look.dark,
                    onPick: (d) => setState(() => _look = _look.copyWith(dark: d)),
                  ),
                  if (hasOpacity) ...[
                    _Label('Opacity ${(_look.fill * 100).round()}%'),
                    Slider(
                      value: _look.fill,
                      min: _look.style == WidgetCardStyle.liquid ? 0.12 : 0.55,
                      max: _look.style == WidgetCardStyle.liquid ? 0.30 : 0.85,
                      onChanged: (x) => setState(() => _look = _look.copyWith(opacity: x)),
                    ),
                  ],
                  const _Label('Corner radius'),
                  _Chips<double>(
                    values: const [20, 28, 36],
                    label: (r) => r.round().toString(),
                    selected: _look.radius,
                    onPick: (r) => setState(() => _look = _look.copyWith(radius: r)),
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

/// The brand colors as card colors, or "Theme" for none.
class _Swatches extends StatelessWidget {
  const _Swatches({required this.selected, required this.onPick});

  final Color? selected;
  final ValueChanged<Color?> onPick;

  static const _colors = <(String, Color)>[
    ('Camel', Color(0xFFAF9164)),
    ('Ivory Mist', Color(0xFFF7F3E3)),
    ('Silver', Color(0xFFB3B6B7)),
    ('Molten Lava', Color(0xFF6F1A07)),
    ('Dark Coffee', Color(0xFF2B2118)),
  ];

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
