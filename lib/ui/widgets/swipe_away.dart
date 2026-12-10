import 'package:material_ui/material_ui.dart';

/// Snack bar content that can be swiped up or down to dismiss it. A snack bar
/// takes one dismiss direction, so give it [DismissDirection.horizontal] for
/// left and right and wrap its content in this for up and down.
class SwipeAway extends StatelessWidget {
  const SwipeAway({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragEnd: (_) =>
          ScaffoldMessenger.of(context).hideCurrentSnackBar(),
      // Padding gives a finger something to land on above and below the text.
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: child,
      ),
    );
  }
}
