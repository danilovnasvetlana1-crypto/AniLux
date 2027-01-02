import 'package:anilux/member.dart';
import 'package:anilux/winter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anilux/design.dart';
import 'package:anilux/globe.dart';

void main() {
  setUp(() {
    snowEnabled.value = false;
  });
  tearDown(() {
    snowEnabled.value = true;
    member.value = {};
  });
  testWidgets('Custom shortcuts keep access to the original actions', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    List<String>? saved;
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: MenuList(onSave: (items) => saved = items),
      ),
    );
    await t.tap(find.byTooltip('Настроить кнопки'));
    await t.pumpAndSettle();
    for (final label in ['Чат', 'Каталог']) {
      final chip = find.widgetWithText(FilterChip, label);
      await t.ensureVisible(chip);
      await t.pumpAndSettle();
      await t.tap(chip);
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Сохранить'));
    await t.pumpAndSettle();
    expect(saved, ['Друзья', 'Вместе', 'Зрители', 'Каталог']);
    expect(find.text('Каталог'), findsOneWidget);
    await t.drag(find.byType(ListView), const Offset(0, -750));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Сообщество'));
    await t.tap(find.text('Сообщество'));
    await t.pumpAndSettle();
    expect(find.text('Чат'), findsOneWidget);
  });
  for (final light in [false, true]) {
    testWidgets(
      'Profile shows measured progress and closes to the right (light=$light)',
      (t) async {
        snowDay.value = light;
        addTearDown(() => snowDay.value = false);
        await t.binding.setSurfaceSize(const Size(320, 600));
        addTearDown(() => t.binding.setSurfaceSize(null));
        member.value = {
          'nick': 'Тест',
          'handle': 'tester',
          'days': 3,
          'seconds': 780,
        };
        await t.pumpWidget(
          MaterialApp(
            theme: light ? dayTheme : theme,
            home: Builder(
              builder: (c) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.push(
                    c,
                    MaterialPageRoute(
                      builder: (_) => const FractionallySizedBox(
                        widthFactor: .85,
                        child: IceProfile(1, 3),
                      ),
                    ),
                  ),
                  child: const Text('Открыть'),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('Открыть'));
        await t.pumpAndSettle();
        expect(find.text('@tester'), findsOneWidget);
        expect(find.text('95 / 100 XP'), findsOneWidget);
        expect(find.text('0 ч 13 м'), findsOneWidget);
        expect(find.text('Награда дня'), findsOneWidget);
        await t.drag(find.byType(ListView), const Offset(0, -1550));
        await t.pumpAndSettle();
        expect(find.bySemanticsLabel('AniLux'), findsOneWidget);
        await t.drag(find.byType(IceProfile), const Offset(115, 0));
        await t.pumpAndSettle();
        expect(find.byType(IceProfile), findsNothing);
      },
    );
  }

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
      expect(find.text('Награда дня'), findsOneWidget);
      await t.tap(find.text('Вместе'));
      await t.pumpAndSettle();
      expect(find.byType(Globe), findsNothing);
      await t.pumpWidget(MaterialApp(theme: dayTheme, home: const MenuList()));
      await t.ensureVisible(find.text('Моё'));
      await t.tap(find.text('Моё'));
      await t.pumpAndSettle();
      expect(find.text('Профиль'), findsOneWidget);
      await t.drag(find.byType(ListView), const Offset(0, -1400));
      await t.pumpAndSettle();
      expect(find.text('Топ зрителей'), findsOneWidget);
      expect(find.text('Настройки'), findsOneWidget);
    },
  );
}
