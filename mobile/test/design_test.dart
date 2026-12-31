import 'package:anilux/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Featured title and bookmark on narrow phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    bool saved = false, opened = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Feature(
            {
              'photo': 'https://example.org/poster.jpg',
              'title': 'Очень длинное название аниме для теста',
              'source': 'AniLibria',
              'format': 'TV',
              'year': '2025',
              'score': 9.1,
            },
            open: () => opened = true,
            save: () => saved = true,
            saved: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    expect(saved, isTrue);
    expect(opened, isFalse);
    await tester.tap(find.text('Смотреть'));
    expect(opened, isTrue);
    expect(tester.takeException(), isNull);
  });

  for (final asset in ['empty_list', 'empty_search', 'error_state']) {
    testWidgets('$asset on compact screen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Notice(
              asset,
              'Ничего не найдено',
              button: FilledButton(
                onPressed: () => tapped = true,
                child: const Text('Открыть каталог'),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 320));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Открыть каталог'));
      expect(tapped, isTrue);
    });
  }
}
