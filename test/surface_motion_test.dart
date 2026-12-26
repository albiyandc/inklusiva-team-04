import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pijat_netra/features/mitra/motion/mitra_motion.dart';

void main() {
  for (final reduced in [true, false]) {
    testWidgets(
      'Status remains readable during reveal, reduced motion: $reduced',
      (tester) async {
        Widget status(String label) => MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: MitraStatusTransition(
              child: Text(label, key: ValueKey(label)),
            ),
          ),
        );
        await tester.pumpWidget(status('Menunggu'));
        await tester.pumpAndSettle();
        await tester.pumpWidget(status('Diterima'));
        expect(find.bySemanticsLabel('Diterima'), findsOneWidget);
        expect(find.text('Menunggu'), findsNothing);
        if (reduced) {
          expect(find.byType(Opacity), findsNothing);
        } else {
          await tester.pump(surfaceDuration ~/ 2);
          expect(
            tester.widget<Opacity>(find.byType(Opacity)).opacity,
            inExclusiveRange(0, 1),
          );
          await tester.pumpAndSettle();
          expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
        }
      },
    );
  }
}
