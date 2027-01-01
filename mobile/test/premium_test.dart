import 'package:flutter_test/flutter_test.dart';
import 'package:anilux/catalog.dart';
import 'package:anilux/search.dart';
import 'package:anilux/schedule.dart';
import 'package:anilux/title_page.dart';
import 'package:anilux/work.dart';

void main() {
  final Json note = {
    'key': 'shiki:1535',
    'title': 'Тетрадь смерти',
    'year': 2006,
    'format': 'TV',
    'alt': 'Death Note',
    'aliases': ['デスノート'],
  };
  test('Full query outranks popular fragments', () {
    final rows = <Json>[
      {'title': 'Ангелы смерти'},
      {'title': 'Тетрадь Хинако'},
      {'title': 'Тетрадь смерти: Перезапись'},
      note,
    ];
    rankResults(rows, 'тетрадь смерти');
    expect(rows.length, 2);
    expect(rows.first, note);
    for (final q in [
      'Death Note',
      'デスノート',
      'Тетрадь смерит',
      'tetrad smerti',
    ]) {
      expect(relevance(note, q), lessThan(99), reason: q);
    }
  });
  test('Wrong external id on live action remake', () {
    expect(
      sameRelease(note, {...note, 'year': 2017, 'format': 'MOVIE'}),
      isFalse,
    );
    for (final k in ['manga', 'documentary', 'music']) {
      expect(animeRecord({'kind': k}), isFalse);
    }
    expect(
      animeRecord({
        'kind': 'movie',
        'tags': ['live-action'],
      }),
      isFalse,
    );
  });
  test('Local day retention and postponement', () {
    final today = DateTime(2027, 1, 2, 12);
    Json event(int delta) => {
      'at': today.add(Duration(hours: delta)).millisecondsSinceEpoch,
      'key': 'shiki:1',
      'next': 1,
    };
    expect(mergeCalendar([event(-2)], [], today).length, 1);
    expect(mergeCalendar([event(-24)], [], today), isEmpty);
    expect(
      mergeCalendar([event(-1)], [event(1)], today).single['postponed'],
      true,
    );
  });
  test('Released episode count and compact statistics', () {
    expect(
      airedCount({}, {'status': 'ongoing', 'episodes': 24, 'episodesAired': 7}),
      7,
    );
    expect(compactNumber(12500), '12,5 тыс.');
  });
  test('Only confirmed main roles across season cast and appearances', () {
    Json entry(int id, List<String> roles) => {
      'character': {'id': id},
      'rolesEn': roles,
    };
    final lead = entry(1, ['Main']);
    expect(
      leadCast([
        entry(1, ['Supporting']),
        lead,
        lead,
        entry(2, ['Supporting']),
        entry(3, []),
        null,
      ]),
      [lead],
    );
    expect(
      leadCast([
        entry(2, ['Supporting']),
      ]),
      isEmpty,
    );
    expect(
      isLead({
        'roles': ['Main'],
      }),
      isTrue,
    );
    expect(isLead({'role': 'Supporting'}), isFalse);
    expect(isLead({}), isFalse);
  });
}
