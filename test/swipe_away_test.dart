import 'package:car_vitals/ui/widgets/swipe_away.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const swipes = {
    'up': Offset(0, -60),
    'down': Offset(0, 60),
    'left': Offset(-500, 0),
    'right': Offset(500, 0),
  };

  for (final swipe in swipes.entries) {
    testWidgets('a swipe ${swipe.key} dismisses the pop up', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SizedBox.expand())),
      );
      ScaffoldMessenger.of(tester.element(find.byType(SizedBox))).showSnackBar(
        SnackBar(
          dismissDirection: DismissDirection.horizontal,
          content: const SwipeAway(child: Text('Logged')),
          action: SnackBarAction(label: 'Undo', onPressed: () {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Logged'), findsOneWidget);

      await tester.fling(find.text('Logged'), swipe.value, 1000);
      await tester.pumpAndSettle();
      expect(find.text('Logged'), findsNothing);
    });
  }
}
