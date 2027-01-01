import 'package:anilux/design.dart';
import 'package:anilux/ice_ui.dart';
import 'package:anilux/mascot.dart';
import 'package:anilux/winter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('A tap goes through once, burst melts and drag is silent', (
    t,
  ) async {
    int hits = 0;
    Widget page(bool off) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: off),
        child: SnowTaps(
          Scaffold(
            body: WinterSky(
              Center(
                child: TextButton(
                  onPressed: () => hits++,
                  child: const Text('Коснуться'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Finder bursts() => find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is SnowPainter,
    );
    await t.pumpWidget(page(false));
    await t.tap(find.text('Коснуться'));
    await t.pump();
    expect(hits, 1);
    expect(bursts(), findsOneWidget);
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    expect(bursts(), findsNothing);
    await t.drag(find.text('Коснуться'), const Offset(0, -90));
    await t.pump();
    expect(bursts(), findsNothing);
    await t.pumpWidget(page(true));
    await t.tap(find.text('Коснуться'));
    await t.pump();
    expect(hits, 2);
    expect(bursts(), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    'Empty screen cycles pet poses and shelf reserves its own space',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: Column(
              children: [
                Expanded(child: Notice('empty_list', 'Список пуст')),
                SnowShelf(),
              ],
            ),
          ),
        ),
      );
      final painter =
          t
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (w) => w is CustomPaint && w.painter is PetPainter,
                    ),
                  )
                  .painter
              as PetPainter;
      expect(painter.alternate, true);
      await t.pump(const Duration(milliseconds: 3500));
      expect(painter.phase.value, greaterThan(.5));
      expect(
        t.getBottomLeft(find.text('Список пуст')).dy,
        lessThan(t.getTopLeft(find.byType(SnowShelf)).dy),
      );
      await t.pumpWidget(const SizedBox());
    },
  );
}
