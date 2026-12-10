import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../app_scope.dart';
import '../data/database.dart';
import '../ui/theme/app_theme.dart';
import '../features/garage/garage_models.dart';
import 'widget_catalog.dart';
import 'widget_data.dart';
import 'widget_kit.dart';
import 'widget_look.dart';

/// How one placed widget looks and which car it shows. Saved in the
/// settings table as JSON under `widget:<Android widget id>`, so it can be
/// changed at any time from the app.
class HomeWidgetConfig {
  const HomeWidgetConfig({
    required this.kind,
    this.vehicleId,
    this.style = WidgetCardStyle.opaque,
    this.theme = ThemeMode.system,
    this.tint,
    this.opacity,
    this.radius = 28,
  });

  /// A [WidgetKind.id].
  final String kind;

  /// Null shows the first car in the garage.
  final int? vehicleId;
  final WidgetCardStyle style;

  /// Follow the phone, or always dark or light.
  final ThemeMode theme;
  final Color? tint;
  final double? opacity;
  final double radius;

  WidgetKind get widgetKind => widgetKindById(kind) ?? widgetKinds.first;

  WidgetLook look(Brightness phone) => WidgetLook(
    style: style,
    dark: switch (theme) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => phone == Brightness.dark,
    },
    opacity: opacity,
    radius: radius,
    tint: tint,
  );

  HomeWidgetConfig copyWith({
    String? kind,
    int? vehicleId,
    WidgetCardStyle? style,
    ThemeMode? theme,
    Color? tint,
    bool clearTint = false,
    double? opacity,
    double? radius,
  }) => HomeWidgetConfig(
    kind: kind ?? this.kind,
    vehicleId: vehicleId ?? this.vehicleId,
    style: style ?? this.style,
    theme: theme ?? this.theme,
    tint: clearTint ? null : (tint ?? this.tint),
    opacity: opacity ?? this.opacity,
    radius: radius ?? this.radius,
  );

  Map<String, Object?> toJson() => {
    'kind': kind,
    'vehicleId': vehicleId,
    'style': style.name,
    'theme': theme.name,
    'tint': tint?.toARGB32(),
    'opacity': opacity,
    'radius': radius,
  };

  static HomeWidgetConfig? fromJson(String text) {
    try {
      final m = (jsonDecode(text) as Map).cast<String, Object?>();
      final kind = m['kind'] as String?;
      if (kind == null || widgetKindById(kind) == null) return null;
      return HomeWidgetConfig(
        kind: kind,
        vehicleId: (m['vehicleId'] as num?)?.toInt(),
        style: WidgetCardStyle.values.firstWhere(
          (s) => s.name == m['style'],
          orElse: () => WidgetCardStyle.opaque,
        ),
        theme: ThemeMode.values.firstWhere(
          (t) => t.name == m['theme'],
          orElse: () => ThemeMode.system,
        ),
        tint: _stoneTint(m['tint']),
        opacity: (m['opacity'] as num?)?.toDouble(),
        radius: (m['radius'] as num?)?.toDouble() ?? 28,
      );
    } catch (_) {
      return null;
    }
  }
}

/// A widget on the home screen, as Android reports it.
class PlacedWidget {
  const PlacedWidget({required this.id, required this.size, this.token});

  final int id;

  /// "4x2", "4x1", "2x2" or "2x3".
  final String size;

  /// Set when the app asked the launcher to add it (see [HomeWidgetService.pin]).
  final String? token;
}

/// What a tap on the widget, or on one of its buttons, opens.
class WidgetTaps {
  const WidgetTaps(this.tap, [this.actions]);

  final String tap;
  final List<String>? actions;
}

/// Payloads match the notification ones the shell already opens:
/// "vehicle:3", "recalls:3", "updateMileage:3", plus "parked:3" and "log:3".
WidgetTaps widgetTapsFor(String kind, int vehicleId) => switch (kind) {
  'recall' => WidgetTaps('recalls:$vehicleId'),
  'parked' => WidgetTaps('parked:$vehicleId'),
  'odometer' => WidgetTaps('updateMileage:$vehicleId'),
  'actions' => WidgetTaps('vehicle:$vehicleId', [
    'log:$vehicleId',
    'updateMileage:$vehicleId',
    'parked:$vehicleId',
    'recalls:$vehicleId',
  ]),
  _ => WidgetTaps('vehicle:$vehicleId'),
};

/// The Kotlin side (HomeWidgets.kt).
abstract class HomeWidgetBridge {
  Future<List<PlacedWidget>> list();

  /// Shows the drawn pictures: maps with id, path, tap and actions.
  Future<void> apply(List<Map<String, Object?>> items);

  /// Asks the launcher to add a widget of [size]. False if it cannot.
  Future<bool> pin(String size, String token);

  /// The widget tap or setup request that opened the app, if any.
  Future<Map<String, Object?>?> initial();

  /// Sends the app to the background, back to the home screen.
  Future<void> toBackground();

  /// A PNG of the real Google map centred on [lat], [lng], [width] by
  /// [height] pixels, in the Maps [style] JSON. Null without a Maps key or
  /// when the map does not load.
  Future<String?> mapImage({
    required double lat,
    required double lng,
    required int width,
    required int height,
    double zoom = 16,
    String? style,
  });

  /// A widget was added or removed.
  Stream<void> get changed;

  /// A widget was tapped, or asked to be set up, while the app was running.
  Stream<Map<String, Object?>> get opened;
}

class ChannelHomeWidgetBridge implements HomeWidgetBridge {
  ChannelHomeWidgetBridge() {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'changed':
          _changed.add(null);
        case 'open':
          _opened.add((call.arguments as Map).cast<String, Object?>());
      }
    });
  }

  static const _channel = MethodChannel('car_vitals/widgets');
  final _changed = StreamController<void>.broadcast();
  final _opened = StreamController<Map<String, Object?>>.broadcast();

  @override
  Stream<void> get changed => _changed.stream;

  @override
  Stream<Map<String, Object?>> get opened => _opened.stream;

  @override
  Future<List<PlacedWidget>> list() async {
    final list = await _channel.invokeListMethod<Map<Object?, Object?>>('list') ?? const [];
    return [
      for (final m in list)
        PlacedWidget(
          id: (m['id'] as num).toInt(),
          size: m['size'] as String,
          token: m['token'] as String?,
        ),
    ];
  }

  @override
  Future<void> apply(List<Map<String, Object?>> items) =>
      _channel.invokeMethod('apply', {'items': items});

  @override
  Future<bool> pin(String size, String token) async =>
      await _channel.invokeMethod<bool>('pin', {'size': size, 'token': token}) ?? false;

  @override
  Future<Map<String, Object?>?> initial() async =>
      (await _channel.invokeMapMethod<String, Object?>('initial'));

  @override
  Future<void> toBackground() => _channel.invokeMethod('toBackground');

  @override
  Future<String?> mapImage({
    required double lat,
    required double lng,
    required int width,
    required int height,
    double zoom = 16,
    String? style,
  }) =>
      _channel.invokeMethod<String>('mapImage', {
        'lat': lat,
        'lng': lng,
        'width': width,
        'height': height,
        'zoom': zoom,
        'style': style,
      });
}

/// Draws a widget to a PNG file. Swapped out in tests.
abstract class WidgetPainter {
  /// Returns the file path, or null if drawing failed.
  Future<String?> paint(int widgetId, Widget widget, Size size);
}

/// Draws off screen, at the phone's pixel density, into the app's folder.
class FileWidgetPainter implements WidgetPainter {
  /// The pixel density widgets are drawn at.
  static const double pixelRatio = 2.75;

  @override
  Future<String?> paint(int widgetId, Widget widget, Size size) async {
    final bytes = await renderWidgetPng(widget, size, pixelRatio: pixelRatio);
    if (bytes == null) return null;
    final dir = Directory('${(await getApplicationSupportDirectory()).path}/widgets');
    await dir.create(recursive: true);
    final file = File('${dir.path}/$widgetId.png');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}

/// Lays out, paints and encodes [child] at [size] without showing it.
Future<Uint8List?> renderWidgetPng(Widget child, Size size, {double pixelRatio = 3}) async {
  final view = ui.PlatformDispatcher.instance.implicitView;
  if (view == null) return null;
  final boundary = RenderRepaintBoundary();
  final renderView = RenderView(
    view: view,
    child: RenderPositionedBox(child: boundary),
    configuration: ViewConfiguration(
      logicalConstraints: BoxConstraints.tight(size),
      physicalConstraints: BoxConstraints.tight(size),
    ),
  );
  final pipeline = PipelineOwner()..rootNode = renderView;
  renderView.prepareInitialFrame();
  final build = BuildOwner(focusManager: FocusManager());
  final root = RenderObjectToWidgetAdapter<RenderBox>(
    container: boundary,
    child: MediaQuery(
      data: const MediaQueryData(),
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    ),
  ).attachToRenderTree(build);
  build
    ..buildScope(root)
    ..finalizeTree();
  pipeline
    ..flushLayout()
    ..flushCompositingBits()
    ..flushPaint();
  final image = await boundary.toImage(pixelRatio: pixelRatio);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data?.buffer.asUint8List();
}

/// Keeps the home screen widgets in step with the garage: draws each placed
/// widget from its saved settings, and redraws when the data changes.
class HomeWidgetService extends ChangeNotifier {
  HomeWidgetService({
    required this.db,
    required this.garage,
    required this.bridge,
    required this.painter,
  });

  final AppDatabase db;
  final GarageStore garage;
  final HomeWidgetBridge bridge;
  final WidgetPainter painter;

  static const _prefix = 'widget:';
  static const _pendingPrefix = 'widget_pending:';

  List<PlacedWidget> _placed = const [];
  Map<int, HomeWidgetConfig> _configs = const {};

  /// Widgets on the home screen, with their settings.
  List<PlacedWidget> get placed => _placed;
  HomeWidgetConfig? configFor(int id) => _configs[id];

  bool _running = false;
  bool _again = false;

  /// Reads what is placed, gives new widgets their settings, forgets removed
  /// ones and redraws them all. Never throws: widgets must not break the app.
  Future<void> sync() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await _sync();
      } while (_again);
    } catch (e) {
      debugPrint('CarVitals: widget sync failed: $e');
    } finally {
      _running = false;
    }
  }

  Future<void> _sync() async {
    final placed = await bridge.list();
    final saved = await db.settingsWithPrefix(_prefix);
    final pending = await db.settingsWithPrefix(_pendingPrefix);
    final configs = <int, HomeWidgetConfig>{};
    for (final w in placed) {
      var c = HomeWidgetConfig.fromJson(saved['$_prefix${w.id}'] ?? '');
      final token = w.token;
      if (c == null && token != null) {
        final text = pending['$_pendingPrefix$token'];
        if (text != null) {
          c = HomeWidgetConfig.fromJson(text);
          await db.deleteSetting('$_pendingPrefix$token');
        }
      }
      c ??= HomeWidgetConfig(kind: defaultKindFor(w.size).id);
      // A widget keeps its size: a design of another size is replaced.
      if (sizeOf(c.widgetKind) != w.size) c = c.copyWith(kind: defaultKindFor(w.size).id);
      configs[w.id] = c;
      await db.setSetting('$_prefix${w.id}', jsonEncode(c.toJson()));
    }
    final ids = {for (final w in placed) '$_prefix${w.id}'};
    for (final key in saved.keys) {
      if (!ids.contains(key)) await db.deleteSetting(key);
    }
    _placed = placed;
    _configs = configs;
    notifyListeners();
    await _drawAll();
  }

  Future<void> _drawAll() async {
    final items = <Map<String, Object?>>[];
    for (final w in _placed) {
      final item = await _draw(w.id, _configs[w.id]!);
      if (item != null) items.add(item);
    }
    if (items.isNotEmpty) await bridge.apply(items);
  }

  /// Draws one widget. Null when there is no car to show yet.
  Future<Map<String, Object?>?> _draw(int id, HomeWidgetConfig c) async {
    final v = vehicleFor(c);
    if (v == null) return null;
    final kind = c.widgetKind;
    final phone = ui.PlatformDispatcher.instance.platformBrightness;
    final look = c.look(phone);
    final map = kind.id == 'parked' ? await _map(v, kind, look) : null;
    final data = WidgetData.from(v, mapPath: map);
    final photo = data.photoPath;
    if (photo != null) await _precache(ResizeImage(FileImage(File(photo)), width: 600));
    if (map != null) await _precache(FileImage(File(map)));
    final path = await painter.paint(id, kind.build(data, look), Size(kind.width, kind.height));
    if (path == null) return null;
    final taps = widgetTapsFor(kind.id, v.id);
    return {'id': id, 'path': path, 'tap': taps.tap, 'actions': taps.actions};
  }

  /// The real map picture for the Parked map widget, made on the Android
  /// side and kept per spot and theme. Null without a parking spot, without a
  /// Maps key, or when the map does not load: the widget then draws its
  /// placeholder map.
  Future<String?> _map(VehicleSummary v, WidgetKind kind, WidgetLook look) async {
    final spot = v.lastParked;
    if (spot == null) return null;
    final key = mapKey(v.id, look.dark);
    try {
      final path = await bridge.mapImage(
        lat: spot.latitude,
        lng: spot.longitude,
        width: (kind.width * FileWidgetPainter.pixelRatio).round(),
        height: (kind.height * FileWidgetPainter.pixelRatio).round(),
        style: widgetMapStyle(look),
      );
      if (path == null) {
        _maps.remove(key);
      } else {
        _maps[key] = path;
      }
      return path;
    } catch (e) {
      debugPrint('CarVitals: widget map failed: $e');
      return null;
    }
  }

  final Map<String, String> _maps = {};

  static String mapKey(int vehicleId, bool dark) => '$vehicleId:$dark';

  /// The last map picture drawn for a car, for the previews in the app.
  String? mapFor(int vehicleId, bool dark) => _maps[mapKey(vehicleId, dark)];

  /// Loads a picture first, so the widget is drawn with it.
  Future<void> _precache(ImageProvider provider) async {
    final done = Completer<void>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (_, _) {
        if (!done.isCompleted) done.complete();
      },
      onError: (_, _) {
        if (!done.isCompleted) done.complete();
      },
    );
    stream.addListener(listener);
    await done.future.timeout(const Duration(seconds: 3), onTimeout: () {});
    stream.removeListener(listener);
  }

  VehicleSummary? vehicleFor(HomeWidgetConfig c) {
    final cars = garage.data?.vehicles ?? const <VehicleSummary>[];
    if (cars.isEmpty) return null;
    return cars.where((v) => v.id == c.vehicleId).firstOrNull ?? cars.first;
  }

  /// Saves new settings for a placed widget and redraws it.
  Future<void> save(int id, HomeWidgetConfig c) async {
    await db.setSetting('$_prefix$id', jsonEncode(c.toJson()));
    _configs = {..._configs, id: c};
    notifyListeners();
    try {
      final item = await _draw(id, c);
      if (item != null) await bridge.apply([item]);
    } catch (e) {
      debugPrint('CarVitals: widget draw failed: $e');
    }
  }

  /// Asks the launcher to add a new widget with these settings. False when
  /// the launcher cannot; then the widget is added from the home screen.
  Future<bool> pin(HomeWidgetConfig c) async {
    final token = DateTime.now().microsecondsSinceEpoch.toString();
    await db.setSetting('$_pendingPrefix$token', jsonEncode(c.toJson()));
    try {
      return await bridge.pin(sizeOf(c.widgetKind), token);
    } catch (e) {
      debugPrint('CarVitals: widget pin failed: $e');
      return false;
    }
  }

  static String sizeOf(WidgetKind k) => '${k.cols}x${k.rows}';

  static WidgetKind defaultKindFor(String size) =>
      widgetKinds.firstWhere((k) => sizeOf(k) == size, orElse: () => widgetKinds.first);

  static List<WidgetKind> kindsOfSize(String size) =>
      [for (final k in widgetKinds) if (sizeOf(k) == size) k];
}

/// For tests and other platforms: no home screen.
class NoHomeWidgetBridge implements HomeWidgetBridge {
  @override
  Future<List<PlacedWidget>> list() async => const [];
  @override
  Future<void> apply(List<Map<String, Object?>> items) async {}
  @override
  Future<bool> pin(String size, String token) async => false;
  @override
  Future<Map<String, Object?>?> initial() async => null;
  @override
  Future<void> toBackground() async {}
  @override
  Future<String?> mapImage({
    required double lat,
    required double lng,
    required int width,
    required int height,
    double zoom = 16,
    String? style,
  }) async =>
      null;
  @override
  Stream<void> get changed => const Stream.empty();
  @override
  Stream<Map<String, Object?>> get opened => const Stream.empty();
}

/// The Maps style for the Parked map widget. Shops, bus stops and other
/// points of interest are hidden so the spot stands out. Light keeps Google's
/// colors; dark uses the widget's map colors so it sits in the dark card.
String widgetMapStyle(WidgetLook look) {
  String hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  String rule(String feature, String element, String stylers) =>
      '{"featureType":"$feature","elementType":"$element","stylers":[$stylers]}';
  final rules = [
    rule('poi', 'all', '{"visibility":"off"}'),
    rule('transit', 'all', '{"visibility":"off"}'),
  ];
  final k = WK(look);
  if (k.p.isDark) {
    const land = WidgetColors.mapLandDark;
    const road = WidgetColors.mapRoadDark;
    final water = Color.lerp(land, k.route, 0.12)!;
    rules.addAll([
      rule('all', 'geometry', '{"color":"${hex(land)}"}'),
      rule('all', 'labels.text.fill', '{"color":"${hex(k.p.muted)}"}'),
      rule('all', 'labels.text.stroke', '{"color":"${hex(land)}"}'),
      rule('all', 'labels.icon', '{"visibility":"off"}'),
      rule('road', 'geometry', '{"color":"${hex(road)}"}'),
      rule('water', 'geometry', '{"color":"${hex(water)}"}'),
    ]);
  }
  return '[${rules.join(',')}]';
}

/// A saved card color, kept only if it is one of the Stone colors. A widget
/// colored with an older palette (Camel, Ivory Mist and so on) goes back to
/// Auto, so nothing on the home screen keeps the old colors.
Color? _stoneTint(Object? saved) {
  if (saved is! num) return null;
  final c = Color(saved.toInt());
  for (final (_, stone) in StoneColors.swatches) {
    if (stone.toARGB32() == c.toARGB32()) return stone;
  }
  return null;
}
