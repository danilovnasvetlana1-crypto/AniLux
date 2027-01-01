import 'catalog.dart';
import 'library.dart';

String reason(Library l, Json r) {
  final genres = (r['genres'] as List? ?? [])
      .whereType<String>()
      .map((g) => g.toLowerCase())
      .toSet();
  for (final k in ['genres', 'seeds', 'history', 'favorites', 'saved']) {
    for (final v in l.rows(k)) {
      if ((v['genres'] as List? ?? []).any(
        (g) => genres.contains(g.toString().toLowerCase()),
      )) {
        return switch (k) {
          'genres' => 'По любимым жанрам',
          'seeds' => 'По выбранным аниме',
          'history' => 'Вы смотрели «${titleOnly(v)}»',
          'favorites' => 'По жанрам избранного',
          _ => 'По жанрам вашего списка',
        };
      }
    }
  }
  return 'Откройте для себя';
}

int installment(Json item) {
  final text = '${item["title"]} ${item["alt"] ?? ""}'.toLowerCase();
  final m = RegExp(
    r'(?:сезон|season|часть)\s*(\d+)|(\d+)(?:-й|nd|rd|th)?\s*(?:сезон|season|часть)',
  ).firstMatch(text);
  return m == null ? 1 : int.tryParse(m[1] ?? m[2]!) ?? 1;
}

bool follows(Json candidate, Json watched) {
  final n = installment(candidate);
  if (n <= 1 || installment(watched) != n - 1) return false;
  String base(Json item) => titleOnly(item)
      .toLowerCase()
      .replaceFirst(RegExp(r'\s*[:(\-]?\s*(?:сезон|season|часть|\d+).*'), '')
      .trim();
  return base(candidate).length >= 3 && base(candidate) == base(watched);
}

List<Json> personal(Library l, List<Json> pool, int cycle) {
  final known = <Json>[];
  final formats = <String, int>{};
  final lengths = <int, int>{};
  final scores = <String, int>{};
  final excluded = <String>{};
  String tag(String raw) {
    final g = raw.toLowerCase();
    return const {
          'fantasy': 'фэнтези',
          'romance': 'романтика',
          'action': 'экшен',
          'adventure': 'приключения',
          'comedy': 'комедия',
          'drama': 'драма',
          'horror': 'ужасы',
          'mystery': 'детектив',
          'sports': 'спорт',
          'sci-fi': 'фантастика',
          'slice of life': 'повседневность',
        }[g] ??
        g;
  }

  Iterable<String> tags(Json item) =>
      ((item['genres'] as List?) ?? []).whereType<String>().map(tag);
  for (final entry in {
    'genres': 10,
    'seeds': 8,
    'history': 2,
    'saved': 2,
    'favorites': 6,
    'hearts': 7,
    'rated': 1,
    'shelves': 4,

    'ignored': -3,
  }.entries) {
    for (final r in l.rows(entry.key)) {
      final rating = l.p.getInt(l.key('score${r["key"]}'));
      final done =
          l.p.getInt(l.key('done:${r["key"]}')) == 1 ||
          r['state'] == 'Просмотрено';
      final value = entry.key == 'ignored'
          ? -3
          : rating != null
          ? rating - 5
          : r['state'] == 'Брошено'
          ? -4
          : done
          ? 5
          : entry.value;
      if (entry.key != 'genres' && entry.key != 'ignored') {
        final f = r['format'];
        final count = r['episodeCount'];
        if (f is String && f != '') formats[f] = (formats[f] ?? 0) + value;
        if (count is int)
          lengths[count ~/ 13] = (lengths[count ~/ 13] ?? 0) + value;
      }
      final duration = l.p.getInt(l.key('duration:${r["key"]}')) ?? 0;
      final pos = l.p.getInt(l.key('pos:${r["key"]}')) ?? 0;
      final boost = entry.key == 'history' && value > 0 && duration > 0
          ? (4 * pos / duration).round().clamp(0, 4)
          : 0;
      for (final genre in tags(r)) {
        scores[genre] = (scores[genre] ?? 0) + value + boost;
      }
      if ([
            'seeds',
            'history',
            'favorites',
            'ignored',
            'hearts',
            'rated',
          ].contains(entry.key) ||
          done ||
          r['state'] == 'Брошено') {
        excluded.add(r['key']);
        known.add(r);
      }
    }
  }
  final unique = {
    for (final r in pool)
      if (installment(r) == 1 &&
          !known.any(
            (v) =>
                v['sid'] != null && 'shiki:${v['sid']}' == r['key'] ||
                v['title'] != null &&
                    r['title'] != null &&
                    v['title'] == r['title'],
          ) &&
          !excluded.contains(r['key']) &&
          l.p.getInt(l.key('done:${r['key']}')) != 1)
        r['key']: r,
  }.values.toList();
  int rank(Json row) =>
      tags(row).fold<int>(0, (n, g) => n + (scores[g] ?? 0)) * 4 +
      (formats[row['format']] ?? 0) +
      (lengths[(row['episodeCount'] ?? 0) ~/ 13] ?? 0);
  unique.sort((a, b) => rank(b).compareTo(rank(a)));
  if (unique.isEmpty) return [];
  final best = unique.take(16).toList();
  final start = cycle * 3 % best.length;
  final result = [...best.skip(start), ...best.take(start)].take(10).toList();
  final discover = unique.skip(16).toList();
  if (discover.isNotEmpty) result.insert(4, discover[cycle % discover.length]);
  return result;
}
