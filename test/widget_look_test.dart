import 'dart:math';

import 'package:car_vitals/widgets_home/widget_look.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  const tints = {
    'Camel': Color(0xFFAF9164),
    'Ivory Mist': Color(0xFFF7F3E3),
    'Silver': Color(0xFFB3B6B7),
    'Molten Lava': Color(0xFF6F1A07),
    'Dark Coffee': Color(0xFF2B2118),
  };

  for (final style in [
    WidgetCardStyle.opaque,
    WidgetCardStyle.translucent,
    WidgetCardStyle.frosted,
  ]) {
    for (final e in tints.entries) {
      test('${style.label} on ${e.key}: text and muted text are at least 4.5 to 1', () {
        final p = WidgetLook(style: style, tint: e.value).palette;
        expect(p.background, e.value);
        expect(contrast(p.text, p.background), greaterThanOrEqualTo(4.5));
        expect(contrast(p.muted, p.background), greaterThanOrEqualTo(4.5));
        expect(contrast(p.accent, p.background), greaterThanOrEqualTo(3));
      });
    }
  }

  test('without a tint the theme palette is used', () {
    expect(const WidgetLook().palette.background, WidgetPalette.dark.background);
    expect(const WidgetLook(dark: false).palette.background, WidgetPalette.light.background);
  });

  test('Clear and Liquid glass keep the theme text, they are mostly see through', () {
    for (final s in [WidgetCardStyle.clear, WidgetCardStyle.liquid]) {
      final p = WidgetLook(style: s, tint: tints['Camel']).palette;
      expect(p.text, WidgetPalette.dark.text);
    }
  });

  test('copyWith can clear a tint', () {
    final l = const WidgetLook().copyWith(tint: tints['Camel']);
    expect(l.tint, isNotNull);
    expect(l.copyWith(clearTint: true).tint, isNull);
  });
}
