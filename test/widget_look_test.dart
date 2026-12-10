import 'dart:math';

import 'package:car_vitals/ui/theme/app_theme.dart';
import 'package:car_vitals/widgets_home/widget_look.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  // The Stone colors offered in the widget editor.
  final tints = {for (final (name, c) in StoneColors.swatches) name: c};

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

  for (final theme in [WidgetPalette.dark, WidgetPalette.light]) {
    test('${theme.isDark ? 'Dark' : 'Light'} widget theme: text, muted and accent read on the card', () {
      expect(contrast(theme.text, theme.background), greaterThanOrEqualTo(4.5));
      expect(contrast(theme.muted, theme.background), greaterThanOrEqualTo(4.5));
      expect(contrast(theme.accent, theme.background), greaterThanOrEqualTo(4.5));
      expect(contrast(theme.carBody, theme.background), greaterThanOrEqualTo(3));
    });
  }

  test('no widget color is the old blue', () {
    const blue = Color(0xFF2563EB);
    for (final c in [
      WidgetPalette.dark.accent, WidgetPalette.light.accent,
      for (final (_, c) in StoneColors.swatches) c,
    ]) {
      expect(c, isNot(blue));
    }
  });

  test('without a tint the theme palette is used', () {
    expect(const WidgetLook().palette.background, WidgetPalette.dark.background);
    expect(const WidgetLook(dark: false).palette.background, WidgetPalette.light.background);
  });

  test('Clear and Liquid glass keep the theme text, they are mostly see through', () {
    for (final s in [WidgetCardStyle.clear, WidgetCardStyle.liquid]) {
      final p = WidgetLook(style: s, tint: tints['Bone']).palette;
      expect(p.text, WidgetPalette.dark.text);
    }
  });

  test('copyWith can clear a tint', () {
    final l = const WidgetLook().copyWith(tint: tints['Bone']);
    expect(l.tint, isNotNull);
    expect(l.copyWith(clearTint: true).tint, isNull);
  });
}
