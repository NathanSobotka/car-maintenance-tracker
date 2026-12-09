// Renders every widget to PNG for a visual check. Run on demand:
//   flutter test test/render_widgets_tool_test.dart --dart-define=RENDER_OUT=<dir>
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_vitals/widgets_home/home_widgets.dart';
import 'package:car_vitals/widgets_home/widget_catalog.dart';
import 'package:car_vitals/widgets_home/widget_look.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_catalog_test.dart' show sample;

const out = String.fromEnvironment('RENDER_OUT');

void main() {
  testWidgets('render all widgets', (tester) async {
    if (out.isEmpty) return;
    final font = FontLoader('Inter')..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Inter.ttf').readAsBytesSync())));
    await tester.runAsync(() => font.load());
    tester.view.physicalSize = const Size(1600, 3400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    for (final empty in [false, true]) {
      for (final dark in [true, false]) {
        final key = GlobalKey();
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(),
              child: RepaintBoundary(
                key: key,
                child: Container(
                  color: const Color(0xFF8A7A66),
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final k in widgetKinds)
                        k.build(sample(empty: empty), WidgetLook(style: WidgetCardStyle.opaque, dark: dark)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        if (!empty && dark) {
          // One picture per design, for the Android widget picker previews.
          for (final k in widgetKinds) {
            final bytes = await tester.runAsync(
              () => renderWidgetPng(k.build(sample(), const WidgetLook()), Size(k.width, k.height), pixelRatio: 2),
            );
            File('$out/kind_${k.id}.png').writeAsBytesSync(bytes!);
          }
        }
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$out/widgets_${empty ? 'empty' : 'full'}_${dark ? 'dark' : 'light'}.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
      }
    }
  });
}
