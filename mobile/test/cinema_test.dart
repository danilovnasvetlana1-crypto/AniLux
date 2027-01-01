import 'package:anilux/catalog.dart';
import 'package:anilux/work.dart';
import 'package:anilux/title_page.dart';
import 'package:anilux/design.dart';
import 'package:anilux/library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Fixture extends TitleData {
  Fixture() : super({'key': 'vost:1', 'title': 'Пример', 'year': '2025'});
  @override
  Future<Json> react(String work, bool? desired) async => {'likes': 0};
  @override
  Future<Json> stats() async => {
    'ratings': 0,
    'viewers': 1,
    'lists': {'completed': 3},
  };
  @override
  Future<List<Release>> loadVoices() async => [
    (
      item: <String, dynamic>{...item, 'source': 'AnimeVost'},
      parts: playlist([
        {'name': '1 серия', 'hd': 'https://example.org/1'},
      ], true),
    ),
  ];
  @override
  Future<Json> metadata() async => {
    'rating': '16+',
    'genres': [
      {'russian': 'Драма'},
    ],
    'info': 'Подробное описание сериала. ' * 14,
    'characterRoles': [
      <String, dynamic>{
        'character': {'id': 1, 'name': 'B'},
        'rolesEn': ['Supporting'],
      },
      <String, dynamic>{
        'character': {'id': 2, 'name': 'A'},
        'rolesEn': ['Main'],
      },
    ],
    'statusesStats': [
      {'status': 'completed', 'count': 4},
    ],
    'scoresStats': [
      {'score': 9, 'count': 4},
    ],
    'companies': [
      <String, dynamic>{'name': 'Studio'},
    ],
    'screenshots': [
      {'originalUrl': ''},
    ],
  };
}

void main() {
  test(
    'Credits merge duties and cast puts every lead before supporting roles',
    () async {
      final data = await Fixture().metadata();
      final roles = data['characterRoles'] as List;
      expect(titleCast([...roles, ...roles]).map((v) => v['character']['id']), [
        2,
        1,
      ]);
      expect(
        airDate({
          'airedOn': {'year': 2024, 'month': 8},
        }),
        lessThan(
          airDate({
            'airedOn': {'year': 2024, 'month': 9},
          }),
        ),
      );
      final crew = production([
        for (final job in ['Режиссёр', 'Сценарист'])
          <String, dynamic>{
            'person': <String, dynamic>{'id': 1},
            'rolesRu': [job],
          },
      ]);
      expect(crew.single['job'], 'Режиссёр · Сценарист');
    },
  );
  testWidgets('Title section order and local rating on 320 dp', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({
      'last:vost:1': 0,
      'duration:vost:1': 100,
      'pos:vost:1': 30,
    });
    final lib = Library(await SharedPreferences.getInstance(), null);
    final data = Fixture();
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: AnimeView(
          data.item,
          lib,
          (_) {},
          (_) {},
          () {},
          () {},
          () => false,
          () => false,
          null,
          source: data,
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Оценки зрителей'), findsNothing);
    expect(find.text('9.00'), findsNothing);
    expect(find.text('16+'), findsOneWidget);
    expect(find.text('Драма'), findsOneWidget);
    expect(find.text('Shikimori ↗'), findsNothing);
    expect(find.text('Трейлер'), findsNothing);
    expect(find.text('Всего · 3'), findsOneWidget);
    double y = -1;
    for (final label in [
      'Продолжить просмотр',
      'Описание',
      'Серии',
      'Кадры из аниме',
      'В списках у зрителей AniLux',

      'Оценки AniLux',
      'Персонажи',
      'Создатели и студии',
    ]) {
      final next = t.getTopLeft(find.text(label)).dy;
      expect(next, greaterThan(y), reason: label);
      y = next;
    }
    final expand = find.text('Читать полностью');
    await t.ensureVisible(expand);
    await t.pump();
    await t.tap(expand);
    await t.pump();
    expect(find.text('Свернуть'), findsOneWidget);
    final rate = find.byTooltip('Оценить');
    await t.ensureVisible(rate);
    await t.pump();
    Future<void> choose(Finder button) async {
      await t.tap(rate);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(button);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pump();
    }

    await choose(find.widgetWithText(ActionChip, '8'));
    expect(lib.p.getInt('scorevost:1'), 8);
    await choose(find.widgetWithText(ActionChip, '6'));
    expect(lib.p.getInt('scorevost:1'), 6);
    await choose(find.text('Удалить оценку'));
    expect(lib.p.getInt('scorevost:1'), isNull);
    expect(lib.rows('rated'), isEmpty);
  });
}
