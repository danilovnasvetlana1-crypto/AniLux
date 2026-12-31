import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilux/library.dart';

void main() {
  test(
    'Guest, first and second account have separate watch positions and history',
    () async {
      SharedPreferences.setMockInitialValues({
        'history': ['{"key":"vost:11"}'],
        'vost:11:ep1': 10,
      });
      final p = await SharedPreferences.getInstance();
      final guest = Library(p, null),
          a = Library(p, 'one'),
          b = Library(p, 'two');
      await p.setInt(a.key('vost:11:ep1'), 42);
      await p.setStringList(a.key('history'), ['{"key":"vost:42"}']);
      expect(guest.rows('history').single['key'], 'vost:11');
      expect(a.rows('history').single['key'], 'vost:42');
      expect(b.rows('history'), isEmpty);
      expect(p.getInt(b.key('vost:11:ep1')), isNull);
      expect(p.getInt(guest.key('vost:11:ep1')), 10);
    },
  );
  test('Recommendations exclude known titles and favor overlapping genres', () {
    final liked = {
      'key': 'a',
      'genres': ['A', 'B'],
    };
    final matches = recommend(
      [
        liked,
        {
          'key': 'b',
          'genres': ['B'],
        },
        {
          'key': 'c',
          'genres': ['A', 'B'],
        },
        {
          'key': 'd',
          'genres': ['X'],
        },
      ],
      [liked],
    );
    expect(matches.map((r) => r['key']), ['c', 'b']);
  });
}
