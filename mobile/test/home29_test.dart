import 'package:flutter_test/flutter_test.dart';
import 'package:anilux/catalog.dart';

void main() {
  test('Featured keeps the matching year, studio and artwork together', () {
    final Json title = {
      'key': 'shiki:1',
      'title': 'Пример',
      'year': '2026',
      'photo': 'catalog',
    };
    final Json older = {...title, 'key': 'libria:1', 'year': '2024'};
    final Json dub = {
      ...title,
      'key': 'vost:2',
      'title': 'Пример / Example [1 из 12]',
      'photo': 'studio',
    };
    expect(sameRelease(title, older), false);
    expect(
      featured(
        [
          [older],
          [dub],
        ],
        [title],
      ).first,
      dub,
    );
    expect(directPv('https://www.youtube.com/watch?v=abc'), isNull);
    expect(directPv('https://example.org/pv.m3u8?x=1'), isNotNull);
  });
}
