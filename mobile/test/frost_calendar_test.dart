import 'package:anilux/player.dart';
import 'package:anilux/catalog.dart';
import 'package:anilux/explore.dart';
import 'package:anilux/library.dart';
import 'package:anilux/schedule.dart';
import 'package:anilux/search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Quality priority respects manual settings and low traffic', () {
    expect(chooseStream(['HD', 'SD'], null, true), 'SD');
    expect(chooseStream(['720p', '480p'], '720p', true), '720p');
    expect(chooseStream(['720p', '480p'], null, true), '480p');
    expect(chooseStream(['HD'], 'SD', false), 'HD');
  });
  test('Airings sort by instant across offsets and omit invalid dates', () {
    Json row(String at, int id) => {
      'next_episode_at': at,
      'next_episode': 2,
      'anime': {'id': id, 'name': 'Title'},
    };
    final events = parseCalendar([
      row('2026-11-20T01:20:00+05:00', 2),
      row('2026-11-19T19:00:00Z', 1),
      row('bad', 3),
    ]);
    expect(events.map((v) => v['key']), ['shiki:1', 'shiki:2']);
    expect(air(events.last), DateTime.utc(2026, 11, 19, 20, 20).toLocal());
    expect(day(DateTime(2028, 3, 1), -1), DateTime(2028, 2, 29));
  });
  test('Partial, transliterated, Japanese alias and one edit', () {
    expect(near('Атака титанов', 'ataka titanov'), isTrue);
    expect(near('Атака титанов', 'тиданов'), isTrue);
    expect(near('Атака титанов', 'слово'), isFalse);
    expect(
      relatedQuery([
        {
          'key': 'a',
          'aliases': ['進撃の巨人'],
        },
      ], '巨人'),
      hasLength(1),
    );
  });
  test(
    'Following seasons stay out of discovery and match previous titles',
    () async {
      SharedPreferences.setMockInitialValues({});
      final l = Library(await SharedPreferences.getInstance(), null);
      final first = <String, dynamic>{'title': 'История', 'key': 'shiki:1'};
      final sequel = <String, dynamic>{
        'title': 'История 2 сезон',
        'key': 'shiki:2',
      };
      expect(follows(sequel, first), isTrue);
      expect(personal(l, [first, sequel], 0), [first]);
      l.number('done:shiki:1', 1);
      expect(personal(l, [first, sequel], 0), isEmpty);
    },
  );
  test('Feed cache merges parallel calls and isolates accounts', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final cache = ResultsCache(Library(p, 'first'));
    int hits = 0;
    Future<List<Json>> fetch() async {
      hits++;
      return [
        {'key': 'test'},
      ];
    }

    await Future.wait([cache.load('home', fetch), cache.load('home', fetch)]);
    expect(hits, 1);
    expect(
      (await cache.load('home', () async => throw Exception())).single['key'],
      'test',
    );
    expect(ResultsCache(Library(p, 'other')).read('home'), isEmpty);
  });
}
