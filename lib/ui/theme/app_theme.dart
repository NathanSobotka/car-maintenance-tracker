import 'package:material_ui/material_ui.dart';

/// Color tokens from DESIGN.md. Widgets use these names, never raw hex values.
abstract final class AppColors {
  static const Color background = Color(0xFFF4F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);
  static const Color text = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF475569);
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryText = Color(0xFF1D4ED8);
  static const Color primarySoft = Color(0xFFE0E7FF);
  static const Color primarySoftText = Color(0xFF1E3A8A);
  static const Color outline = Color(0xFFCBD5E1);
  static const Color warningFill = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color warningText = Color(0xFF92400E);
  static const Color successBg = Color(0xFFDCFCE7);
  static const Color successText = Color(0xFF166534);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color dangerText = Color(0xFF991B1B);
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Behind a receipt photo shown full screen.
  static const Color viewerBackground = Color(0xFF000000);
}

/// Sizes, radii and spacing from DESIGN.md. One mockup pixel is one logical pixel.
abstract final class AppSpace {
  static const double screenSide = 20;
  static const double homeTop = 28;
  static const double detailTop = 20;

  static const double heroRadius = 20;
  static const double listCardRadius = 16;
  static const double statTileRadius = 14;
  static const double chipRadius = 12;
  static const double cardButtonRadius = 12;
  static const double mainButtonRadius = 26;
  static const double addCarRadius = 22;

  static const double bottomBarHeight = 72;
  static const double borderWidth = 1;
  static const double minTap = 44;
}

/// Text styles from DESIGN.md. Inter is a variable font, so each weight is set
/// on the wght axis as well as on fontWeight.
abstract final class AppText {
  /// The mockups were drawn in a browser, which lays Inter out with the font's
  /// ascent (0.96875 em) and descent (0.2412 em) each rounded to whole pixels.
  /// For example a 15px line is 19px tall and a 13px line is 16px. Without an
  /// explicit height, Flutter adds the font's line gap and every text block
  /// comes out taller than the mockup.
  static double lineHeightFor(double size) =>
      ((size * 0.96875).round() + (size * 0.2412).round()) / size;

  static TextStyle _inter(double size, int weight, Color color) => TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.values[(weight ~/ 100) - 1],
        fontVariations: [FontVariation('wght', weight.toDouble())],
        color: color,
        height: lineHeightFor(size),
      );

  static final TextStyle screenTitle = _inter(30, 700, AppColors.text);
  static final TextStyle detailTitle = _inter(24, 700, AppColors.text);
  static final TextStyle sectionTitle = _inter(18, 700, AppColors.text);
  static final TextStyle cardTitle = _inter(20, 700, AppColors.text);
  static final TextStyle cardTitleSmall = _inter(17, 700, AppColors.text);

  /// Reminder rows on Home.
  static final TextStyle rowTitle = _inter(15, 600, AppColors.text);

  /// Service record cards.
  static final TextStyle recordTitle = _inter(16, 600, AppColors.text);
  static final TextStyle rowValue = _inter(14, 600, AppColors.text);
  static final TextStyle recordCost = _inter(15, 600, AppColors.text);

  /// Hero card mileage.
  static final TextStyle bodyLarge = _inter(15, 400, AppColors.textMuted);

  /// Subtitle, compact card mileage.
  static final TextStyle body = _inter(14, 400, AppColors.textMuted);

  /// Bar caption, row subtitle, record subtitle.
  static final TextStyle caption = _inter(13, 400, AppColors.textMuted);

  /// Stat tile label.
  static final TextStyle captionSmall = _inter(12, 400, AppColors.textMuted);

  static final TextStyle statValue = _inter(18, 700, AppColors.text);

  /// Chip text. The color is set by the status.
  static TextStyle chip(Color color) => _inter(13, 600, color);

  static final TextStyle buttonSmall =
      _inter(14, 600, AppColors.primarySoftText);
  static TextStyle button(Color color) => _inter(15, 600, color);
  static final TextStyle buttonLarge = _inter(16, 700, AppColors.onPrimary);
  static final TextStyle link = _inter(15, 600, AppColors.primaryText);

  /// Form fields: the label above a field, the typed value and the hint.
  static final TextStyle fieldLabel = _inter(13, 600, AppColors.textMuted);
  static final TextStyle fieldValue = _inter(16, 400, AppColors.text);
  static final TextStyle fieldHint = _inter(16, 400, AppColors.textMuted);
  static final TextStyle fieldError = _inter(13, 400, AppColors.dangerText);

  /// A row in a picker sheet, and its "type it instead" action.
  static final TextStyle pickerRow = _inter(16, 500, AppColors.text);
  static final TextStyle pickerAction = _inter(16, 600, AppColors.primaryText);

  /// Bottom bar labels.
  static final TextStyle tabLabel = _inter(13, 500, AppColors.textMuted);
  static final TextStyle tabLabelActive =
      _inter(13, 700, AppColors.primaryText);

  /// Segmented tabs on the detail screen.
  static final TextStyle segmentedTab = _inter(14, 500, AppColors.textMuted);
  static final TextStyle segmentedTabActive =
      _inter(14, 700, AppColors.primaryText);
}

/// Colors for a vehicle's status, shared by the chip and the progress bar.
enum VehicleStatus {
  dueSoon(
    background: AppColors.warningBg,
    foreground: AppColors.warningText,
    fill: AppColors.warningFill,
  ),
  allCaughtUp(
    background: AppColors.successBg,
    foreground: AppColors.successText,
    fill: AppColors.primary,
  ),
  // DESIGN.md has no danger fill token yet, so the bar uses the danger text color.
  overdue(
    background: AppColors.dangerBg,
    foreground: AppColors.dangerText,
    fill: AppColors.dangerText,
  );

  const VehicleStatus({
    required this.background,
    required this.foreground,
    required this.fill,
  });

  final Color background;
  final Color foreground;

  /// The short words for the chip on a compact card.
  String get label => switch (this) {
        VehicleStatus.dueSoon => 'Due soon',
        VehicleStatus.allCaughtUp => 'All caught up',
        VehicleStatus.overdue => 'Overdue',
      };
  final Color fill;
}

/// The one ThemeData for the app.
abstract final class AppTheme {
  static ThemeData get light {
    final base = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      surface: AppColors.surface,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      outline: AppColors.outline,
      outlineVariant: AppColors.border,
      onSurface: AppColors.text,
      surface: AppColors.surface,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: base,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      dividerColor: AppColors.border,
      // No ripples: the mockups show no ripple colors. Press feedback is a
      // small scale (see PressFeedback).
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      // Messages and Undo float above the bottom bar instead of covering it,
      // so the tabs stay tappable while one shows.
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        insetPadding: EdgeInsets.fromLTRB(
          AppSpace.screenSide,
          0,
          AppSpace.screenSide,
          AppSpace.bottomBarHeight + 12,
        ),
      ),
    );
  }
}
