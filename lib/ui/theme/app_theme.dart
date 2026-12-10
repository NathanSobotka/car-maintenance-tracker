import 'package:material_ui/material_ui.dart';

/// The four Stone colors the palette is built from (DESIGN.md, Color).
abstract final class StoneColors {
  static const Color smokyBlack = Color(0xFF11120D);
  static const Color oliveDrab = Color(0xFF565449);
  static const Color bone = Color(0xFFD8CFBC);
  static const Color floralWhite = Color(0xFFFFFBF4);

  /// The card colors offered in the widget editor, in this order.
  static const swatches = <(String, Color)>[
    ('Smoky black', smokyBlack),
    ('Olive drab', oliveDrab),
    ('Bone', bone),
    ('Floral white', floralWhite),
  ];
}

/// One complete set of color tokens. DESIGN.md lists both. The Stone mockups
/// are docs/mockups/a_home_stone_* and a_vehicle_detail_stone_*. Every text on
/// background pair is at least 4.5 to 1 (test/palette_test.dart checks it).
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

  // Stone, light: floral white background, bone cards, smoky black text,
  // olive drab buttons and active tab (DESIGN.md, Color).
  static const AppPalette light = AppPalette(
    background: StoneColors.floralWhite,
    surface: StoneColors.bone,
    border: Color(0xFFC2B8A3),
    text: StoneColors.smokyBlack,
    textMuted: Color(0xFF4D4B41),
    primary: StoneColors.oliveDrab,
    primaryText: StoneColors.oliveDrab,
    primarySoft: Color(0xFFC8BEA8),
    primarySoftText: StoneColors.smokyBlack,
    outline: Color(0xFF8F8877),
    warningFill: Color(0xFFAC5A24),
    warningBg: Color(0xFFF2DCC6),
    warningText: Color(0xFF7E3F15),
    successBg: Color(0xFFE0E2CC),
    successText: Color(0xFF46502C),
    dangerBg: Color(0xFFF0D5CB),
    dangerText: Color(0xFF80331F),
    onPrimary: StoneColors.floralWhite,
  );

  // Stone, dark: smoky black background, a lighter shade of it for cards,
  // bone highlights, floral white text, olive drab tiles and chips.
  static const AppPalette dark = AppPalette(
    background: StoneColors.smokyBlack,
    surface: Color(0xFF1C1D16),
    border: Color(0xFF2E2F25),
    text: StoneColors.floralWhite,
    textMuted: Color(0xFFA8A08F),
    primary: StoneColors.bone,
    primaryText: StoneColors.bone,
    primarySoft: StoneColors.oliveDrab,
    primarySoftText: StoneColors.floralWhite,
    outline: Color(0xFF4A4A3E),
    warningFill: Color(0xFFD9894B),
    warningBg: Color(0xFF3B2A1B),
    warningText: Color(0xFFE6A06A),
    successBg: Color(0xFF272B1D),
    successText: Color(0xFFB4BA8E),
    dangerBg: Color(0xFF3A201A),
    dangerText: Color(0xFFE0998A),
    onPrimary: StoneColors.smokyBlack,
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

/// Colors the home screen widgets draw with (DESIGN.md, "Theme values" under
/// Widgets, and the Stone widget mockups). Kept here so no widget file holds a
/// hex value. A widget can be dark while the app is light, so these do not
/// follow the app's palette.
abstract final class WidgetColors {
  // Card themes.
  static const Color darkBackground = StoneColors.smokyBlack;
  static const Color darkBorder = Color(0xFF2A2B22);
  static const Color darkText = StoneColors.floralWhite;
  static const Color darkMuted = Color(0xFFA8A08F);
  static const Color darkTrack = Color(0xFF3A3A30);
  static const Color darkAccent = Color(0xFFD9894B);
  static const Color darkGreyDot = StoneColors.oliveDrab;

  static const Color lightBackground = StoneColors.floralWhite;
  static const Color lightBorder = Color(0xFFE3DACA);
  static const Color lightText = StoneColors.smokyBlack;
  static const Color lightMuted = Color(0xFF6E6859);
  static const Color lightTrack = Color(0xFFE6DECD);
  static const Color lightAccent = Color(0xFFAC5A24);
  static const Color lightGreyDot = Color(0xFFA8A08F);

  /// The due soon accent on a card the user colored, by the text it carries.
  static const Color tintAccentOnLight = Color(0xFF7E3F15);
  static const Color tintAccentOnDark = Color(0xFFE6A06A);

  // Status and drawing colors, dark then light.
  static const Color goodDark = Color(0xFFB4BA8E);
  static const Color goodLight = Color(0xFF46502C);
  static const Color badDark = Color(0xFFE0998A);
  static const Color badLight = Color(0xFF80331F);
  static const Color routeDark = StoneColors.bone;
  static const Color routeLight = StoneColors.oliveDrab;
  static const Color goalDark = StoneColors.bone;
  static const Color goalLight = StoneColors.smokyBlack;

  /// The recall alert card's wash and rim.
  static const Color alertWash = Color(0xFF80331F);
  static const Color alertRimDark = Color(0x80E0998A);

  // The parked map placeholder.
  static const Color mapLandDark = Color(0xFF1C1D16);
  static const Color mapLandLight = Color(0xFFE6DECD);
  static const Color mapRoadDark = Color(0xFF34352B);
  static const Color mapRoadLight = StoneColors.floralWhite;
  static const Color mapPinDotDark = StoneColors.floralWhite;
  static const Color mapPinDotLight = StoneColors.floralWhite;

  // The drawn car: bone on dark cards, smoky black on light ones.
  static const Color carBodyDark = StoneColors.bone;
  static const Color carRoofDark = Color(0xFFB9B09D);
  static const Color carBodyLight = StoneColors.smokyBlack;
  static const Color carRoofLight = Color(0xFF2E2F25);
  static const Color carWheel = StoneColors.oliveDrab;
  static const Color carGlass = Color(0x59FFFBF4);
  static const Color headlight = StoneColors.floralWhite;
  static const Color taillight = Color(0xFFC0563A);

  // Glass effects: white and black washes, not palette colors.
  static const Color glassRim = Color(0x33FFFFFF);
  static const Color frostRim = Color(0x3DFFFFFF);
  static const Color glassWhite = Color(0xFFFFFFFF);
  static const Color glassBlack = Color(0xFF000000);
  static const Color shineTop = Color(0x47FFFFFF);
  static const Color shineEnd = Color(0x00FFFFFF);
  static const Color innerGlow = Color(0x38FFFFFF);
  static const Color rimBright = Color(0xB3FFFFFF);
  static const Color rimFaint = Color(0x1AFFFFFF);
  static const Color clearTextShadow = Color(0xA6000000);

  /// Sample wallpapers in the widget editor, busy on purpose so the see
  /// through styles can be judged. Warm, no blue.
  static const wallpapers = <List<Color>>[
    [Color(0xFFD9894B), Color(0xFF565449)],
    [Color(0xFFD8CFBC), Color(0xFF7E3F15)],
    [Color(0xFF8C8F5E), Color(0xFF11120D)],
  ];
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
