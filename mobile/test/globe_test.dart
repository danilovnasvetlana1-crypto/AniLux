import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anilux/design.dart';
import 'package:anilux/globe.dart';

void main() {
  testWidgets(
    'Light panel scrolls and keeps profile reachable on a small phone',
    (t) async {
      await t.binding.setSurfaceSize(const Size(320, 600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          theme: dayTheme,
          home: Scaffold(
            body: Builder(
              builder: (c) => TextButton(
                onPressed: () => showModalBottomSheet<String>(
                  context: c,
                  isScrollControlled: true,
                  builder: (_) => const Globe(),
                ),
                child: const Text('Меню'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Меню'));
      await t.pump(const Duration(milliseconds: 350));
      await t.pump(const Duration(milliseconds: 350));
      expect(find.text('Настройки'), findsOneWidget);
      await t.drag(find.byType(Globe), const Offset(0, -35));
      await t.pump(const Duration(milliseconds: 350));
      expect(find.text('Смотреть вместе'), findsOneWidget);
      await t.tap(find.text('Смотреть вместе'));
      await t.pumpAndSettle();
      expect(find.byType(Globe), findsNothing);
      await t.pumpWidget(MaterialApp(theme: dayTheme, home: const MenuList()));
      expect(find.text('Профиль'), findsOneWidget);
      expect(find.text('Настройки'), findsOneWidget);
    },
  );
}
