import 'dart:convert';
import 'catalog.dart';
import 'library.dart';

String folded(String value) {
  const ru = 'абвгдеёжзийклмнопрстуфхцчшщъыьэюя';
  const en = [
    'a',
    'b',
    'v',
    'g',
    'd',
    'e',
    'e',
    'zh',
    'z',
    'i',
    'y',
    'k',
    'l',
    'm',
    'n',
    'o',
    'p',
    'r',
    's',
    't',
    'u',
    'f',
    'h',
    'ts',
    'ch',
    'sh',
    'sch',
    '',
    'y',
    '',
    'e',
    'yu',
    'ya',
  ];
  return value
      .toLowerCase()
      .replaceAllMapped(RegExp('[а-яё]'), (m) => en[ru.indexOf(m[0]!)])
      .replaceAll(RegExp(r'[^a-z0-9ぁ-ヿ一-鿿]'), '');
}

bool near(String candidate, String query) {
  final a = folded(candidate), b = folded(query);
  if (b.isEmpty) return false;
  if (a.contains(b)) return true;
  if (b.length < 4 || b.length > 80) return false;
  for (int start = 0; start <= a.length - b.length + 1; start++) {
    int i = start, j = 0;
    while (i < a.length && j < b.length && a[i] == b[j]) {
      i++;
      j++;
    }
    if (j >= b.length - 1 ||
        (i + 1 < a.length &&
            a[i] == b[j + 1] &&
            a[i + 1] == b[j] &&
            a.startsWith(b.substring(j + 2), i + 2)) ||
        a.startsWith(b.substring(j + 1), i) ||
        a.startsWith(b.substring(j), i + 1) ||
        a.startsWith(b.substring(j + 1), i + 1))
      return true;
  }
  return false;
}

List<Json> relatedQuery(List<Json> items, String query) => {
  for (final r in items)
    if ([
      r['title'],
      r['alt'],
      ...?(r["aliases"] as List?),
    ].whereType<String>().any((s) => near(s, query)))
      r['key']: r,
}.values.toList();

class ResultsCache {
  final Library l;
  ResultsCache(this.l);
  final active = <String, Future<List<Json>>>{};
  List<Json> read(String id) {
    try {
      final text = l.p.getString(l.key('cache35.$id'));
      if (text != null) return List<Json>.from(jsonDecode(text));
    } catch (_) {}
    return [];
  }

  Future<List<Json>> load(
    String id,
    Future<List<Json>> Function() fetch, {
    bool store = true,
  }) => active.putIfAbsent(id, () async {
    try {
      final rows = await fetch();
      if (store && rows.isNotEmpty) {
        final text = jsonEncode(rows);
        if (text.length < 220000)
          await l.p.setString(l.key('cache35.$id'), text);
      }
      return rows;
    } catch (_) {
      final saved = store ? read(id) : <Json>[];
      if (saved.isEmpty) rethrow;
      return saved;
    } finally {
      active.remove(id);
    }
  });
}

String reverseLatin(String s) {
  var text = s.toLowerCase();
  const pairs = {
    'shch': 'щ',
    'sch': 'щ',
    'zh': 'ж',
    'ch': 'ч',
    'sh': 'ш',
    'ya': 'я',
    'yu': 'ю',
    'yo': 'ё',
    'ts': 'ц',
    'kh': 'х',
  };
  pairs.forEach((a, b) => text = text.replaceAll(a, b));
  const latin = 'abvgdezijklmnoprstufhy';
  const ru = 'абвгдезийклмнопрстуфхы';
  return text
      .split('')
      .map((c) => latin.contains(c) ? ru[latin.indexOf(c)] : c)
      .join();
}

int relevance(Json r, String q) {
  final needle = folded(q);
  if (needle.isEmpty) return 99;
  final titles = [
    titleOnly(r),
    r['alt'],
    ...?(r['aliases'] as List?),
    ...r['title'].toString().split(' / ').skip(1),
  ];
  var best = 99;
  for (final (i, v) in titles.indexed) {
    if (v is! String) continue;
    final name = folded(v);
    final score = name == needle
        ? (i < 2 ? i : 2)
        : name.contains(needle)
        ? 3
        : near(v, q)
        ? 4
        : 99;
    if (score < best) best = score;
  }
  return best;
}

void rankResults(List<Json> rows, String query) {
  if (query.trim().isEmpty) return;
  final scores = {for (final r in rows) r: relevance(r, query)};
  rows.removeWhere((r) => scores[r] == 99);
  rows.sort((a, b) {
    final c = scores[a]!.compareTo(scores[b]!);
    if (c != 0) return c;
    final x = int.tryParse('${a["year"]}') ?? 9999,
        y = int.tryParse('${b["year"]}') ?? 9999;
    return x.compareTo(y);
  });
}
