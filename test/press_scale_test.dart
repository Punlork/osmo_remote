import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osmo_remote/core/theme/dimens.dart';
import 'package:osmo_remote/core/widgets/press_scale.dart';

void main() {
  testWidgets('shrinks while pressed, springs back on release', (tester) async {
    var buzzes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: PressScale(
            haptic: () async => buzzes++,
            child: const SizedBox(width: 100, height: 100),
          ),
        ),
      ),
    );
    double scale() => tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

    final gesture = await tester.startGesture(tester.getCenter(find.byType(PressScale)));
    await tester.pump();
    expect(scale(), Motion.pressScale);
    expect(buzzes, 1);

    await gesture.up();
    await tester.pump();
    expect(scale(), 1);
  });
}
