import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../theme/app_theme.dart';

/// Remembers when a screen's list first appeared, so its cards stagger in on
/// the first load only. A lazy list rebuilds cards as they scroll back into
/// view, and those must not animate again.
class StaggerClock {
  StaggerClock([DateTime Function()? now]) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  DateTime? _start;

  /// The delay for item [index], or null when it should simply appear: past
  /// the first load, or past the 8 staggered items.
  Duration? delayFor(int index) {
    final now = _now();
    final start = _start ??= now;
    final window = Motion.staggerStep * Motion.staggerMaxItems + Motion.medium;
    if (now.difference(start) > window) return null;
    final step = index < Motion.staggerMaxItems ? index : Motion.staggerMaxItems;
    return Motion.staggerStep * step;
  }
}

/// Fades a card in with a 12 px upward slide (DESIGN.md, Staggered card
/// enter). Shows the final state at once when animations are off.
class StaggeredEnter extends StatefulWidget {
  const StaggeredEnter({
    super.key,
    required this.clock,
    required this.index,
    required this.child,
  });

  final StaggerClock clock;
  final int index;
  final Widget child;

  /// How far the card slides up while it fades in.
  static const double slide = 12;

  @override
  State<StaggeredEnter> createState() => _StaggeredEnterState();
}

class _StaggeredEnterState extends State<StaggeredEnter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: Motion.medium);
  late final Animation<double> _t =
      CurvedAnimation(parent: _controller, curve: Motion.standard);
  Timer? _timer;
  bool _animate = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted || _animate) return;
    final delay = widget.clock.delayFor(widget.index);
    if (delay == null || MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    _animate = true;
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      _timer = Timer(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) {
        final t = _t.value;
        if (t == 1) return child!;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, StaggeredEnter.slide * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

/// A number that counts up from 0 the first time it shows, and from its old
/// value after that (DESIGN.md, Number count up). Whole numbers while it runs.
class CountUpText extends StatelessWidget {
  const CountUpText({
    super.key,
    required this.value,
    required this.format,
    required this.style,
  });

  final num value;
  final String Function(num value) format;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.resolve(context, Motion.slow);
    if (duration == Duration.zero) return Text(format(value), style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Motion.standard,
      builder: (context, v, _) => Text(
        // The final frame shows the exact value, cents included.
        format(v == value ? value : v.round()),
        style: style,
      ),
    );
  }
}

/// Grey blocks shown while the first data loads, only if that takes longer
/// than 150 ms (DESIGN.md, Skeleton shimmer). A pale band sweeps across them.
class LoadingSkeleton extends StatefulWidget {
  const LoadingSkeleton({super.key});

  /// Shorter loads show nothing, so a fast open never flashes grey.
  static const Duration showAfter = Duration(milliseconds: 150);

  @override
  State<LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: Motion.slow * 2,
  );
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(LoadingSkeleton.showAfter, () {
      if (!mounted) return;
      setState(() => _visible = true);
      if (!MediaQuery.disableAnimationsOf(context)) _sweep.repeat();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sweep.dispose();
    super.dispose();
  }

  Widget _block(double height, {double? width, double radius = 8}) => Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(radius),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.expand();
    final blocks = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screenSide,
        AppSpace.homeTop,
        AppSpace.screenSide,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _block(32, width: 160),
          const SizedBox(height: 10),
          _block(16, width: 120),
          const SizedBox(height: 22),
          for (var i = 0; i < 3; i++) ...[
            _block(76, radius: AppSpace.heroRadius),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
    return Semantics(
      label: 'Loading',
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _sweep,
          child: blocks,
          builder: (context, child) {
            final x = _sweep.value * 3 - 1; // -1 to 2, across and off
            return ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment(x - 1, 0),
                end: Alignment(x + 1, 0),
                colors: const [
                  AppColors.border,
                  AppColors.background,
                  AppColors.border,
                ],
              ).createShader(rect),
              child: child,
            );
          },
        ),
      ),
    );
  }
}

/// Drag the thumb past 85 percent to confirm. Released early, it springs back.
/// A light haptic marks the confirm (DESIGN.md, Slide to confirm). With
/// animations off it still works, and the snap back is instant.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
  });

  final String label;
  final VoidCallback onConfirmed;

  /// How far the thumb must travel, as a share of the track.
  static const double threshold = 0.85;

  static const double height = 56;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pos =
      AnimationController.unbounded(vsync: this);
  bool _done = false;

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  void _release(double travel) {
    if (_done) return;
    if (_pos.value >= SlideToConfirm.threshold) {
      _done = true;
      _pos.value = 1;
      HapticFeedback.lightImpact();
      widget.onConfirmed();
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _pos.value = 0;
    } else {
      _pos.animateWith(SpringSimulation(Motion.spring, _pos.value, 0, 0));
    }
  }

  @override
  Widget build(BuildContext context) {
    const thumb = SlideToConfirm.height - 8;
    return LayoutBuilder(
      builder: (context, constraints) {
        final travel = constraints.maxWidth - thumb - 8;
        return Semantics(
          button: true,
          label: widget.label,
          hint: 'Double tap and hold, or drag to the end',
          onTap: () {
            // Screen readers cannot drag: a double tap confirms.
            if (_done) return;
            _done = true;
            widget.onConfirmed();
          },
          child: Container(
            height: SlideToConfirm.height,
            decoration: BoxDecoration(
              color: AppColors.dangerBg,
              borderRadius: BorderRadius.circular(SlideToConfirm.height / 2),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Center(
                  child: ExcludeSemantics(
                    child: Text(
                      widget.label,
                      style: AppText.body.copyWith(
                        color: AppColors.dangerText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: _pos,
                  builder: (context, child) => Positioned(
                    left: 4 + travel * _pos.value.clamp(0.0, 1.0),
                    child: child!,
                  ),
                  child: GestureDetector(
                    onHorizontalDragUpdate: (d) {
                      if (_done) return;
                      _pos.stop();
                      _pos.value =
                          (_pos.value + d.delta.dx / travel).clamp(0.0, 1.0);
                    },
                    onHorizontalDragEnd: (_) => _release(travel),
                    onHorizontalDragCancel: () => _release(travel),
                    child: Container(
                      width: thumb,
                      height: thumb,
                      decoration: const BoxDecoration(
                        color: AppColors.dangerText,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
