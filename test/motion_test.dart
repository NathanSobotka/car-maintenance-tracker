import 'package:car_vitals/ui/motion.dart';
import 'package:car_vitals/ui/widgets/motion_widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget child, {bool reduceMotion = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  group('StaggerClock', () {
    test('staggers the first eight, then shows the rest at once', () {
      var now = DateTime(2026, 1, 1);
      final clock = StaggerClock(() => now);
      expect(clock.delayFor(0), Duration.zero);
      expect(clock.delayFor(1), Motion.staggerStep);
      expect(clock.delayFor(7), Motion.staggerStep * 7);
      // Items past the cap share the last step instead of waiting longer.
      expect(clock.delayFor(40), Motion.staggerStep * Motion.staggerMaxItems);
    });

    test('items built after the first load do not animate', () {
      var now = DateTime(2026, 1, 1);
      final clock = StaggerClock(() => now);
      expect(clock.delayFor(0), isNotNull);
      now = now.add(const Duration(seconds: 2));
      expect(clock.delayFor(3), isNull);
    });
  });

  testWidgets('StaggeredEnter fades in and slides up 12 px', (tester) async {
    final clock = StaggerClock();
    await tester.pumpWidget(host(
      StaggeredEnter(clock: clock, index: 0, child: const Text('Card')),
    ));
    // First frame: transparent and 12 px low.
    final start = tester.widget<Opacity>(find.byType(Opacity));
    expect(start.opacity, lessThan(0.1));
    final lowY = tester.getTopLeft(find.text('Card')).dy;

    await tester.pumpAndSettle();
    expect(find.byType(Opacity), findsNothing);
    expect(lowY - tester.getTopLeft(find.text('Card')).dy,
        closeTo(StaggeredEnter.slide, 1));
  });

  testWidgets('StaggeredEnter shows the final state when animations are off',
      (tester) async {
    await tester.pumpWidget(host(
      StaggeredEnter(clock: StaggerClock(), index: 5, child: const Text('Card')),
      reduceMotion: true,
    ));
    expect(find.byType(Opacity), findsNothing);
    expect(find.text('Card'), findsOneWidget);
  });

  testWidgets('CountUpText counts up, then shows the exact value',
      (tester) async {
    Widget count(num v) => host(CountUpText(
          value: v,
          format: (n) => '$n',
          style: const TextStyle(),
        ));
    await tester.pumpWidget(count(100));
    expect(find.text('0'), findsOneWidget);
    await tester.pump(Motion.slow ~/ 2);
    final mid = int.parse(
        (tester.widget<Text>(find.byType(Text)).data) ?? '0');
    expect(mid, inInclusiveRange(1, 99));
    await tester.pumpAndSettle();
    expect(find.text('100'), findsOneWidget);

    // A later change counts from the old value, not from 0.
    await tester.pumpWidget(count(120));
    await tester.pump(Motion.fast);
    final after = int.parse(tester.widget<Text>(find.byType(Text)).data!);
    expect(after, greaterThanOrEqualTo(100));
    await tester.pumpAndSettle();
    expect(find.text('120'), findsOneWidget);
  });

  testWidgets('CountUpText shows the value at once when animations are off',
      (tester) async {
    await tester.pumpWidget(host(
      CountUpText(value: 48250, format: (n) => '$n', style: const TextStyle()),
      reduceMotion: true,
    ));
    expect(find.text('48250'), findsOneWidget);
  });

  testWidgets('LoadingSkeleton waits 150 ms before showing anything',
      (tester) async {
    await tester.pumpWidget(host(const SizedBox(
      width: 300,
      height: 600,
      child: LoadingSkeleton(),
    )));
    expect(find.bySemanticsLabel('Loading'), findsNothing);
    await tester.pump(LoadingSkeleton.showAfter + const Duration(milliseconds: 10));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    // Remove it so the repeating sweep stops before the test ends.
    await tester.pumpWidget(host(const SizedBox()));
  });

  group('SlideToConfirm', () {
    testWidgets('confirms past 85 percent and buzzes lightly', (tester) async {
      var confirmed = 0;
      final haptics = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String);
          }
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      await tester.pumpWidget(host(SizedBox(
        width: 300,
        child: SlideToConfirm(label: 'Slide to delete', onConfirmed: () => confirmed++),
      )));
      await tester.drag(find.byIcon(Icons.arrow_forward), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(confirmed, 1);
      expect(haptics, ['HapticFeedbackType.lightImpact']);
    });

    testWidgets('springs back when released early', (tester) async {
      var confirmed = 0;
      await tester.pumpWidget(host(SizedBox(
        width: 300,
        child: SlideToConfirm(label: 'Slide to delete', onConfirmed: () => confirmed++),
      )));
      final home = tester.getCenter(find.byIcon(Icons.arrow_forward));
      // 60 percent of the way: short of the 85 percent line.
      await tester.drag(find.byIcon(Icons.arrow_forward), const Offset(130, 0));
      await tester.pumpAndSettle();
      expect(confirmed, 0);
      expect(tester.getCenter(find.byIcon(Icons.arrow_forward)).dx,
          closeTo(home.dx, 1));
    });

    testWidgets('a screen reader can confirm with a double tap',
        (tester) async {
      var confirmed = 0;
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(host(SizedBox(
        width: 300,
        child: SlideToConfirm(label: 'Slide to delete', onConfirmed: () => confirmed++),
      )));
      tester.semantics.tap(find.semantics.byLabel('Slide to delete'));
      await tester.pump();
      expect(confirmed, 1);
      handle.dispose();
    });
  });
}
