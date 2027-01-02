import 'package:anilux/community.dart';
import 'package:anilux/member.dart';
import 'package:anilux/library.dart';
import 'package:anilux/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'Visit, task and pass rewards survive reload without duplicates',
    () async {
      final p = await SharedPreferences.getInstance();
      await creditVisit(p, '2026-12-29');
      await creditVisit(p, '2027-01-03');
      await creditVisit(p, '2027-01-03');
      expect(calendarDays(p.getStringList('visits')!, DateTime(2027, 1)), {3});
      expect(claimPass(p, 10), false);
      expect(completeQuest(p, 'play', '2027-01-03'), true);
      expect(completeQuest(p, 'play', '2027-01-03'), false);
      expect(claimPass(p, 10), true);
      expect(claimPass(p, 10), false);
      await p.reload();
      expect(p.getInt('coins'), 40);
      expect(p.getInt('xp'), 10);
      expect(claimPass(p, 10), false);
      expect(completeQuest(p, 'play', '2027-01-04'), true);
    },
  );
  testWidgets('Level progress and batch pass claim', (t) async {
    member.value = {'id': 'test', 'days': 3, 'seconds': 780};
    addTearDown(() => member.value = {});
    await t.pumpWidget(
      MaterialApp(theme: theme, home: const Awards(levels: true)),
    );
    expect(find.text('Уровень 1'), findsOneWidget);
    expect(find.textContaining('до следующего уровня 5 XP'), findsOneWidget);
    member.value = {...member.value, 'seconds': 840};
    await t.pump();
    expect(find.text('Уровень 2'), findsOneWidget);
    final p = await SharedPreferences.getInstance();
    await p.setInt('xp', 60);
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(body: Quests(p, true)),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Забрать все · +60 AniMON'));
    await t.pumpAndSettle();
    expect(p.getInt('coins'), 60);
    expect(claimPass(p, 30), false);
    expect(claimPass(p, 100), false);
  });
  for (final light in [true, false]) {
    testWidgets('Guest goals and daily panel at 320 dp, light=$light', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(320, 600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final p = await SharedPreferences.getInstance();
      await creditVisit(p, today());
      await p.setStringList('saved', ['{}', '{}', '{}']);
      final goals = deviceGoals(p, Library(p, null));
      expect(deviceGoals(p, Library(p, 'other'))[1].$2, 0);
      await t.pumpWidget(
        MaterialApp(
          theme: light ? dayTheme : theme,
          home: Awards(local: goals),
        ),
      );
      await t.tap(find.text('Открыты'));
      await t.pumpAndSettle();
      expect(find.text('Моя подборка'), findsOneWidget);
      expect(find.text('Первый просмотр'), findsNothing);
      await t.pumpWidget(
        MaterialApp(
          theme: light ? dayTheme : theme,
          home: Scaffold(body: Quests(p, false)),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Награда дня получена'), findsOneWidget);
      await t.drag(find.byType(ListView).first, const Offset(0, -1100));
      await t.pumpAndSettle();
      expect(find.text('Календарь входа'), findsOneWidget);
    });
  }
}
