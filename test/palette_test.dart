import 'dart:math';

import 'package:car_vitals/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Color;

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double contrast(Color a, Color b) {
  final x = _luminance(a), y = _luminance(b);
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  // Every text color the app puts on a background, as DESIGN.md pairs them.
  List<(String, Color, Color)> textPairs(AppPalette p) => [
        ('text on background', p.text, p.background),
        ('text on surface', p.text, p.surface),
        ('textMuted on background', p.textMuted, p.background),
        ('textMuted on surface', p.textMuted, p.surface),
        ('primaryText on background', p.primaryText, p.background),
        ('primaryText on surface', p.primaryText, p.surface),
        ('primarySoftText on primarySoft', p.primarySoftText, p.primarySoft),
        ('warningText on warningBg', p.warningText, p.warningBg),
        ('successText on successBg', p.successText, p.successBg),
        ('dangerText on dangerBg', p.dangerText, p.dangerBg),
        ('dangerText on surface', p.dangerText, p.surface),
        ('onPrimary on primary', p.onPrimary, p.primary),
      ];

  for (final (name, palette) in [
    ('light', AppPalette.light),
    ('dark', AppPalette.dark),
  ]) {
    test('every $name text pair is at least 4.5 to 1', () {
      for (final (label, fg, bg) in textPairs(palette)) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5),
            reason: '$name: $label');
      }
    });

    test('$name progress and dot colors stand out from the card', () {
      expect(contrast(palette.warningFill, palette.surface),
          greaterThanOrEqualTo(3));
      expect(
          contrast(palette.primary, palette.surface), greaterThanOrEqualTo(3));
    });
  }

  test('the dark palette is really dark and differs from light', () {
    expect(_luminance(AppPalette.dark.background), lessThan(0.05));
    expect(_luminance(AppPalette.dark.surface), lessThan(0.05));
    expect(_luminance(AppPalette.light.background), greaterThan(0.8));
    expect(AppPalette.dark.surface, isNot(AppPalette.light.surface));
  });

  test('AppColors follows the palette it is given', () {
    addTearDown(() => AppColors.use(AppPalette.light));
    AppColors.use(AppPalette.dark);
    expect(AppColors.background, AppPalette.dark.background);
    expect(AppText.body.color, AppPalette.dark.textMuted);
    expect(VehicleStatus.dueSoon.background, AppPalette.dark.warningBg);
    AppColors.use(AppPalette.light);
    expect(AppColors.background, AppPalette.light.background);
    expect(AppText.body.color, AppPalette.light.textMuted);
  });
}
