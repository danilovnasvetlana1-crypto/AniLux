import 'package:flutter_test/flutter_test.dart';
import 'package:anilux/catalog.dart';

void main() {
  test('AniList titles and scores', () {
    final row = parse(Source.list, {
      'data': {
        'Page': {
          'media': [
            {
              'id': 1,
              'title': {'romaji': 'Test'},
              'averageScore': 85,
            },
          ],
        },
      },
    }).single;
    expect(row['title'], 'Test');
    expect(row['meta'], '★ 8.5');
    expect(playable(row), false);
    expect(() => parse(Source.list, {'errors': []}), throwsFormatException);
  });
  test('AniLibria relative poster and episode sorting', () {
    final row = parse(Source.libria, {
      'data': [
        {
          'id': 1,
          'name': {'main': 'Имя'},
          'poster': {'src': '/a.jpg'},
        },
      ],
    }).single;
    expect(row['photo'], '$libria/a.jpg');
    expect(playable(row), true);
    final list = playlist({
      'episodes': [
        {'ordinal': 2, 'hls_720': 'https://example.org/2'},
        {'ordinal': 1, 'hls_480': 'https://example.org/1'},
      ],
    }, false);
    expect(list.first.name, 'Серия 1');
    expect(playlist({'is_blocked_by_geo': true}, false), isEmpty);
  });
  test('AnimeVost fallback', () {
    expect(
      playlist([
        {'name': '1', 'hd': '', 'std': 'https://example.org/a'},
      ], true).single.streams.values.first.path,
      '/a',
    );
  });
  test('Shikimori', () {
    expect(
      parse(Source.shiki, [
        {'id': 42, 'name': 'Name', 'russian': 'Имя'},
      ]).single['title'],
      'Имя',
    );
  });
}
