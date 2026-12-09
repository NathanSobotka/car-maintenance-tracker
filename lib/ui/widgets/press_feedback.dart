import 'package:material_ui/material_ui.dart';

import '../motion.dart';

/// Makes anything tappable shrink slightly while pressed (DESIGN.md, press
/// feedback). No ripple, so cards keep the look the mockups show.
class PressFeedback extends StatefulWidget {
  const PressFeedback({super.key, required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => _set(true),
        onTapUp: widget.onTap == null ? null : (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? Motion.pressScale : 1,
          duration: Motion.resolve(context, Motion.fast),
          curve: Motion.standard,
          child: widget.child,
        ),
      ),
    );
  }
}
