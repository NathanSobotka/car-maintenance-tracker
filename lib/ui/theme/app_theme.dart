import 'package:material_ui/material_ui.dart';

/// One complete set of color tokens. DESIGN.md lists both: light is the
/// original, dark was mocked up in docs/mockups/a_home_dark and
/// a_vehicle_detail_dark. Every text on background pair is at least 4.5 to 1
/// (test/palette_test.dart checks it).
class AppPalette {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.primary,
    required this.primaryText,
    required this.primarySoft,
    required this.primarySoftText,
    required this.outline,
    required this.warningFill,
    required this.warningBg,
    required this.warningText,
    required this.successBg,
    required this.successText,
    required this.dangerBg,
    required this.dangerText,
    required this.onPrimary,
  });

  final Color background;
  final Color surface;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color primary;
  final Color primaryText;
  final Color primarySoft;
  final Color primarySoftText;
  final Color outline;
  final Color warningFill;
  final Color warningBg;
  final Color warningText;
  final Color successBg;
  final Color successText;
  final Color dangerBg;
  final Color dangerText;
  final Color onPrimary;

  static const AppPalette light = AppPalette(
    // Ivory Mist, Dark Coffee, Camel, Silver and Molten Lava (DESIGN.md, Color).
    background: Color(0xFFF7F3E3),
    surface: Color(0xFFFFFDF7),
    border: Color(0xFFE3DAC3),
    text: Color(0xFF2B2118),
    textMuted: Color(0xFF65563F),
    primary: Color(0xFF2B2118),
    primaryText: Color(0xFF6F1A07),
    primarySoft: Color(0xFFEADFC4),
    primarySoftText: Color(0xFF4F3A1E),
    outline: Color(0xFFB3B6B7),
    warningFill: Color(0xFF9A7236),
    warningBg: Color(0xFFF1E5CB),
    warningText: Color(0xFF6B4A12),
    successBg: Color(0xFFE4EBD3),
    successText: Color(0xFF3C5A24),
    dangerBg: Color(0xFFF4DDD5),
    dangerText: Color(0xFF6F1A07),
    onPrimary: Color(0xFFF7F3E3),
  );

  static const AppPalette dark = AppPalette(
    background: Color(0xFF2B2118),
    surface: Color(0xFF372B20),
    border: Color(0xFF4D3F30),
    text: Color(0xFFF7F3E3),
    textMuted: Color(0xFFB3B6B7),
    primary: Color(0xFFAF9164),
    primaryText: Color(0xFFD9C197),
    primarySoft: Color(0xFF463826),
    primarySoftText: Color(0xFFE8D6B0),
    outline: Color(0xFF66584A),
    warningFill: Color(0xFFE0A93B),
    warningBg: Color(0xFF463315),
    warningText: Color(0xFFF0CB7A),
    successBg: Color(0xFF26331B),
    successText: Color(0xFFA9D18E),
    dangerBg: Color(0xFF4A1E14),
    dangerText: Color(0xFFF2A58F),
    onPrimary: Color(0xFF2B2118),
  );
}

/// Color tokens from DESIGN.md. Widgets use these names, never raw hex values.
///
/// They read the active palette, which the app sets from the theme the user
/// picked ([use]). Widgets read them inside `build`, and the app rebuilds the
/// screen when the palette changes, so a switch needs no restart. Because they
/// are not compile time constants, do not put them in a `const` expression.
abstract final class AppColors {
  static AppPalette _palette = AppPalette.light;

  /// Makes [palette] the one every token reads.
  static void use(AppPalette palette) => _palette = palette;

  static AppPalette get palette => _palette;

  static Color get background => _palette.background;
  static Color get surface => _palette.surface;
  static Color get border => _palette.border;
  static Color get text => _palette.text;
  static Color get textMuted => _palette.textMuted;
  static Color get primary => _palette.primary;
  static Color get primaryText => _palette.primaryText;
  static Color get primarySoft => _palette.primarySoft;
  static Color get primarySoftText => _palette.primarySoftText;
  static Color get outline => _palette.outline;
  static Color get warningFill => _palette.warningFill;
  static Color get warningBg => _palette.warningBg;
  static Color get warningText => _palette.warningText;
  static Color get successBg => _palette.successBg;
  static Color get successText => _palette.successText;
  static Color get dangerBg => _palette.dangerBg;
  static Color get dangerText => _palette.dangerText;
  static Color get onPrimary => _palette.onPrimary;

  /// Behind a receipt photo shown full screen. Black in both themes.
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

  static TextStyle get screenTitle => _inter(30, 700, AppColors.text);
  static TextStyle get detailTitle => _inter(24, 700, AppColors.text);
  static TextStyle get sectionTitle => _inter(18, 700, AppColors.text);
  static TextStyle get cardTitle => _inter(20, 700, AppColors.text);
  static TextStyle get cardTitleSmall => _inter(17, 700, AppColors.text);

  /// Reminder rows on Home.
  static TextStyle get rowTitle => _inter(15, 600, AppColors.text);

  /// Service record cards.
  static TextStyle get recordTitle => _inter(16, 600, AppColors.text);
  static TextStyle get rowValue => _inter(14, 600, AppColors.text);
  static TextStyle get recordCost => _inter(15, 600, AppColors.text);

  /// Hero card mileage.
  static TextStyle get bodyLarge => _inter(15, 400, AppColors.textMuted);

  /// Subtitle, compact card mileage.
  static TextStyle get body => _inter(14, 400, AppColors.textMuted);

  /// Bar caption, row subtitle, record subtitle.
  static TextStyle get caption => _inter(13, 400, AppColors.textMuted);

  /// Stat tile label.
  static TextStyle get captionSmall => _inter(12, 400, AppColors.textMuted);

  static TextStyle get statValue => _inter(18, 700, AppColors.text);

  /// Chip text. The color is set by the status.
  static TextStyle chip(Color color) => _inter(13, 600, color);

  static TextStyle get buttonSmall => _inter(14, 600, AppColors.primarySoftText);
  static TextStyle button(Color color) => _inter(15, 600, color);
  static TextStyle get buttonLarge => _inter(16, 700, AppColors.onPrimary);
  static TextStyle get link => _inter(15, 600, AppColors.primaryText);

  /// Form fields: the label above a field, the typed value and the hint.
  static TextStyle get fieldLabel => _inter(13, 600, AppColors.textMuted);
  static TextStyle get fieldValue => _inter(16, 400, AppColors.text);
  static TextStyle get fieldHint => _inter(16, 400, AppColors.textMuted);
  static TextStyle get fieldError => _inter(13, 400, AppColors.dangerText);

  /// A row in a picker sheet, and its "type it instead" action.
  static TextStyle get pickerRow => _inter(16, 500, AppColors.text);
  static TextStyle get pickerAction => _inter(16, 600, AppColors.primaryText);

  /// Bottom bar labels.
  static TextStyle get tabLabel => _inter(13, 500, AppColors.textMuted);
  static TextStyle get tabLabelActive => _inter(13, 700, AppColors.primaryText);

  /// Segmented tabs on the detail screen.
  static TextStyle get segmentedTab => _inter(14, 500, AppColors.textMuted);
  static TextStyle get segmentedTabActive => _inter(14, 700, AppColors.primaryText);
}

/// Colors for a vehicle's status, shared by the chip and the progress bar.
enum VehicleStatus {
  dueSoon,
  allCaughtUp,
  overdue;

  Color get background => switch (this) {
        VehicleStatus.dueSoon => AppColors.warningBg,
        VehicleStatus.allCaughtUp => AppColors.successBg,
        VehicleStatus.overdue => AppColors.dangerBg,
      };

  Color get foreground => switch (this) {
        VehicleStatus.dueSoon => AppColors.warningText,
        VehicleStatus.allCaughtUp => AppColors.successText,
        VehicleStatus.overdue => AppColors.dangerText,
      };

  /// The progress bar. DESIGN.md has no danger fill token, so overdue uses the
  /// danger text color.
  Color get fill => switch (this) {
        VehicleStatus.dueSoon => AppColors.warningFill,
        VehicleStatus.allCaughtUp => AppColors.primary,
        VehicleStatus.overdue => AppColors.dangerText,
      };

  /// The short words for the chip on a compact card.
  String get label => switch (this) {
        VehicleStatus.dueSoon => 'Due soon',
        VehicleStatus.allCaughtUp => 'All caught up',
        VehicleStatus.overdue => 'Overdue',
      };
}

/// The ThemeData for the app: one builder, two palettes.
abstract final class AppTheme {
  static ThemeData get light => _build(AppPalette.light, Brightness.light);
  static ThemeData get dark => _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette c, Brightness brightness) {
    final base = ColorScheme.fromSeed(
      seedColor: c.primary,
      brightness: brightness,
      surface: c.surface,
    ).copyWith(
      primary: c.primary,
      onPrimary: c.onPrimary,
      outline: c.outline,
      outlineVariant: c.border,
      onSurface: c.text,
      surface: c.surface,
      // Dialogs, pickers and sheets take these. Keep them on the palette.
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surface,
      surfaceContainerHighest: c.surface,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: base,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      dividerColor: c.border,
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
