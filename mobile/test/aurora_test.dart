import 'package:anilux/catalog.dart';
import 'package:anilux/design.dart';
import 'package:anilux/explore.dart';
import 'package:anilux/library.dart';
import 'package:anilux/manga.dart';
import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Manga catalog filters age and chooses Russian name', () {
    final rows = parseManga({
      'data': [
        for (final kind in ['safe', 'suggestive', 'erotica', 'pornographic'])
          {
            'id': '1',
            'relationships': [],
            'attributes': {
              'contentRating': kind,
              'title': {'en': 'Name'},
              'altTitles': [
                {'ru': 'Имя'},
              ],
              'originalLanguage': 'ko',
            },
          },
      ],
    });
    expect(rows.single['title'], 'Имя');
    expect(rows.single['format'], 'Манхва');
  });
  test('CBZ page order and repeated reads', () {
    final a = Archive();
    for (final n in [10, 1, 2]) {
      a.addFile(ArchiveFile('$n.png', 1, [n]));
    }
    final pages = pagesOf(ZipDecoder().decodeBytes(ZipEncoder().encode(a)));
    expect(pages.map((e) => e.name), ['1.png', '2.png', '10.png']);
    expect(readPage(pages[1]), [2]);
    expect(readPage(pages[1]), [2]);
  });
  test('Manga influences recommendations and ignores dislikes', () async {
    SharedPreferences.setMockInitialValues({});
    final l = Library(await SharedPreferences.getInstance(), null);
    storeRow(l, 'reading', {
      'key': 'md:1',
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
    l.number('page:cbz:test', 8);
    expect(l.p.getInt('page:cbz:test'), 8);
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
      'Манга',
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
    expect(find.text('03 / 08'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    c.dispose();
  });
}
