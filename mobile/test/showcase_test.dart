import 'package:anilux/showcase.dart';
import 'package:anilux/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Compact covers support quick view and save without navigating', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    var saved = false, opened = false;
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 108,
              height: 211,
              child: CatalogCover(
                {
                  'key': 'vost:2',
                  'title': 'Детектив уже мёртв',
                  'format': 'TV',
                  'age': '16+',
                  'year': '2025',
                  'genres': ['Драма'],
                  'info': 'Описание для проверки',
                  'ongoing': true,
                },
                saved: false,
                dense: true,
                open: () => opened = true,
                save: () => saved = true,
              ),
            ),
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.text('16+'), findsOneWidget);
    await t.longPress(find.text('Детектив уже мёртв'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Описание для проверки'), findsOneWidget);
    await t.tap(find.text('В мой список'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(saved, isTrue);
    expect(opened, isFalse);
  });
}
