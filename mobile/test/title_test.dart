import 'package:anilux/title_page.dart';
import 'package:anilux/catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:anilux/design.dart';

class Example extends TitleData {
  Example() : super({'key': 'shiki:1', 'title': 'Пример'});
  @override
  Future<Json> stats() async => {'plays': 10, 'favorites': 3};
  @override
  Future<Json> metadata() async => {
    'info': 'Описание сериала',
    'studios': ['Студия'],
  };
  @override
  Future<List<Release>> loadVoices() async => [
    for (final name in ['AniLibria', 'AnimeVost'])
      (
        item: <String, dynamic>{'source': name},
        parts: List<Episode>.generate(
          12,
          (i) => (
            name: 'Серия ${i + 1}',
            still: null,
            cuts: const <String, (int, int)>{},
            streams: <String, Uri>{},
          ),
        ),
      ),
  ];
}

void main() {
  test('Images respect episode number', () {
    final first = playlist({
      'episodes': [
        {'ordinal': 1, 'hls_720': 'https://example.org/1'},
      ],
    }, false);
    Release other(String n) => (
      item: <String, dynamic>{},
      parts: playlist([
        {
          'name': n,
          'preview': 'http://example.org/a',
          'hd': 'https://example.org/1',
        },
      ], true),
    );
    String? result(String n) =>
        frameFor([(item: <String, dynamic>{}, parts: first), other(n)], 0, 0);
    expect(result('2 серия'), isNull);
    expect(result('1 серия'), 'https://example.org/a');
    expect(russian('Shingeki no Kyojin'), isNull);
  });
  testWidgets('Switch voices and episode pages on narrow screens', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: TitlePanel(Example(), onPlay: (_) {}),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Описание сериала'), findsOneWidget);
    await t.tap(find.text('AnimeVost'));
    await t.pumpAndSettle();
    expect(
      t
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'AnimeVost'))
          .selected,
      isTrue,
    );
    await t.tap(find.byType(DropdownButton<int>));
    await t.pumpAndSettle();
    await t.tap(find.text('Серии 11 – 12').last);
    await t.pumpAndSettle();
    expect(find.text('Серия 12'), findsWidgets);
  });
}
