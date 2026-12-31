import 'package:anilux/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Открыть каталог'));
      expect(tapped, isTrue);
    });
  }
}
