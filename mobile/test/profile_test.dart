import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilux/hub.dart';
import 'package:anilux/member.dart';
import 'package:anilux/community.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Guest menu routes to library', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    String choice = '';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Hub(prefs, (v) => choice = v, null, () {})),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('История'),
      190,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('История'));
    expect(choice, 'История');
  });
  test('Locked titles cannot be equipped', () {
    final m = {'place': 501, 'days': 1, 'seconds': 0, 'badge': 'Олд'};
    expect(badge(m), 'Зритель');
    expect(badges(m), isNot(contains('Мастер')));
    expect(tiles.map((t) => t.$2), isNot(contains('Эфир')));
    expect(tiles.map((t) => t.$2), isNot(contains('Карточки')));
  });
  testWidgets('Centered avatar and title on compact screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              banner({
                'nick': 'Зритель',
                'place': 500,
                'seconds': 3600,
                'days': 2,
                'theme': 1,
              }),
            ],
          ),
        ),
      ),
    );
    expect(tester.getCenter(find.byType(CircleAvatar)).dx, 160);
    expect(find.textContaining('Олд'), findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
