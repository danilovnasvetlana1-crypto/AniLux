import 'package:anilux/catalog.dart';
import 'package:anilux/design.dart';
import 'package:anilux/explore.dart';
import 'package:anilux/library.dart';
import 'package:anilux/shelves.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('History influences recommendations and ignores dislikes', () async {
    SharedPreferences.setMockInitialValues({});
    final l = Library(await SharedPreferences.getInstance(), null);
    storeRow(l, 'history', {
      'key': 'shiki:1',
      'genres': ['Fantasy'],
    });
    final pool = <Json>[
      {
        'key': 'shiki:2',
        'genres': ['Драма'],
      },
      {
        'key': 'shiki:3',
        'genres': ['Фэнтези'],
      },
    ];
    expect(personal(l, pool, 0).first, pool.last);
    storeRow(l, 'ignored', pool.last);
    expect(personal(l, pool, 0).single, pool.first);
  });
  testWidgets('Five working destinations at 320dp', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final seen = <int>[];
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(bottomNavigationBar: LuxBar(0, seen.add)),
      ),
    );
    for (final label in [
      'Главная',
      'Каталог',
      'Расписание',
      'Мой список',
      'Профиль',
    ]) {
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }
    expect(seen, [0, 1, 5, 2, 4]);
  });
  testWidgets('Tap the orbit to move the banner', (t) async {
    final c = PageController();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: c,
                  itemCount: 8,
                  itemBuilder: (_, i) => Text('$i'),
                ),
              ),
              LuxOrbit(c, 8),
            ],
          ),
        ),
      ),
    );
    await t.tap(find.bySemanticsLabel('Рекомендация 3'));
    await t.pumpAndSettle();
    expect(c.page, 2);
    expect(find.text('03 / 08'), findsNothing);
    await t.pumpWidget(const SizedBox());
    c.dispose();
  });
}
