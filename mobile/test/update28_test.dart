import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anilux/artwork.dart';
import 'package:anilux/catalog.dart';
import 'package:anilux/design.dart';
import 'package:anilux/leaderboard.dart';
import 'package:anilux/winter.dart';

void main() {
  test('Alternate poster and combined voice releases', () {
    final item = normalize(Source.shiki, {
      'id': 9253,
      'name': 'Test',
      'image': {'original': 'https://example.com/cover.jpg'},
    });
    expect(artworkUrls(item), [
      'https://example.com/cover.jpg',
      'https://shikimori.io/system/animes/original/9253.jpg',
    ]);
    expect(
      mixReleases([
        [
          item,
          {'key': 'libria:2'},
        ],
        [
          {'key': 'vost:3'},
          item,
        ],
      ]).map((e) => e['key']),
      ['shiki:9253', 'vost:3', 'libria:2'],
    );
    expect(premiere({'year': 2027, 'month': 1, 'day': 2}), '2 янв 2027');
    expect(watchTime(130), '2 ч 10 мин');
  });
  testWidgets('Tap snow does not consume a favorite or a bookmark', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => t.binding.setSurfaceSize(null));
    int hearts = 0, marks = 0, opens = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: SnowTaps(
            Feature(
              {
                'title': 'Аниме',
                'key': 'shiki:1',
                'photo': '',
                'source': 'Shikimori',
                'score': 9,
                'year': '2026',
                'format': 'TV',
              },
              open: () => opens++,
              save: () => marks++,
              saved: false,
              onFavorite: () => hearts++,
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byIcon(Icons.favorite_border_rounded));
    await t.pump();
    expect(hearts, 1);
    expect(marks, 0);
    expect(opens, 0);
    final snow = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is SnowPainter,
    );
    expect(snow, findsOneWidget);
    await t.tap(find.byIcon(Icons.add_rounded));
    await t.pump();
    expect(marks, 1);
    expect(hearts, 1);
    expect(opens, 0);
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(snow, findsNothing);
  });
}
