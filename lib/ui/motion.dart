import 'package:material_ui/material_ui.dart';

/// Motion tokens from DESIGN.md. Every animation takes its duration and curve
/// from here. Do not write durations or curves inline in widgets.
abstract final class Motion {
  /// Button press, chip select, toggle.
  static const Duration fast = Duration(milliseconds: 150);

  /// Card enter, sheet open, tab change.
  static const Duration medium = Duration(milliseconds: 300);

  /// Gauge and progress fill, number count up.
  static const Duration slow = Duration(milliseconds: 600);

  /// Delay between list items on enter. Cap the staggered items at 8.
  static const Duration staggerStep = Duration(milliseconds: 40);
  static const int staggerMaxItems = 8;

  /// Most things entering or changing.
  static const Curve standard = Curves.easeOutCubic;

  /// Screen and hero transitions.
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;

  /// Slide to confirm snap back, pull to refresh.
  static const SpringDescription spring =
      SpringDescription(mass: 1, stiffness: 300, damping: 25);

  /// Press feedback: scale to this on press down.
  static const double pressScale = 0.97;

  /// Respects the phone's "Remove animations" setting: final state at once.
  static Duration resolve(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
