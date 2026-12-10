import 'dart:async';

import 'package:car_vitals/widgets_home/home_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Stands in for HomeWidgets.kt: a list of placed widgets, and what the app
/// last sent to show.
class FakeHomeWidgetBridge implements HomeWidgetBridge {
  List<PlacedWidget> placed = [];
  final Map<int, Map<String, Object?>> shown = {};
  final List<(String, String)> pins = [];
  bool canPin = true;
  int backgroundCalls = 0;
  Map<String, Object?>? first;

  final _changed = StreamController<void>.broadcast();
  final _opened = StreamController<Map<String, Object?>>.broadcast();

  void fireChanged() => _changed.add(null);
  void fireOpened(Map<String, Object?> m) => _opened.add(m);

  @override
  Future<List<PlacedWidget>> list() async => List.of(placed);

  @override
  Future<void> apply(List<Map<String, Object?>> items) async {
    for (final i in items) {
      shown[i['id']! as int] = i;
    }
  }

  @override
  Future<bool> pin(String size, String token) async {
    pins.add((size, token));
    return canPin;
  }

  @override
  Future<Map<String, Object?>?> initial() async {
    final f = first;
    first = null;
    return f;
  }

  @override
  Future<void> toBackground() async => backgroundCalls++;

  /// What [mapImage] returns; the calls are recorded.
  String? map;
  final List<(double, double, int, int)> mapCalls = [];

  @override
  Future<String?> mapImage({
    required double lat,
    required double lng,
    required int width,
    required int height,
    double zoom = 16,
    String? style,
  }) async {
    mapCalls.add((lat, lng, width, height));
    return map;
  }

  @override
  Stream<void> get changed => _changed.stream;

  @override
  Stream<Map<String, Object?>> get opened => _opened.stream;
}

/// Records what would be drawn, without drawing.
class FakeWidgetPainter implements WidgetPainter {
  final List<(int, Size, Widget)> painted = [];

  @override
  Future<String?> paint(int widgetId, Widget widget, Size size) async {
    painted.add((widgetId, size, widget));
    return '/fake/$widgetId.png';
  }
}
