import 'dart:convert';
import 'dart:io';

enum Source { libria, vost, shiki, list }

const labels = ['AniLibria', 'AnimeVost', 'Shikimori', 'AniList'];
typedef Json = Map<String, dynamic>;
const libria = 'https://api.anilibria.app';
const shiki = 'https://shikimori.io';
const vost = 'https://api.animevost.org/v1';
const graph = r'''query Catalog($page:Int!, $search:String){
 Page(page:$page, perPage:20){
 media(type:ANIME,isAdult:false,search:$search,sort:POPULARITY_DESC){
 id idMal title{romaji english native} coverImage{extraLarge large} seasonYear status format genres episodes averageScore description(asHtml:false)
 }}}''';

Future<List<Json>> fetch(
  Source s,
  String query,
  int page, {
  String? genre,
  String? season,
  int? minScore,
  String order = "popularity",
  String? status,
  bool movies = false,
  bool rated = false,
}) async {
  final client = HttpClient()..userAgent = 'AniLux/2.0 (Android)';
  final pages = {'page': '$page'};
  String? body;
  late Uri uri;
  switch (s) {
    case Source.libria:
      uri = query.isEmpty
          ? Uri.parse(
              '$libria/api/v1/anime/catalog/releases',
            ).replace(queryParameters: {...pages, 'limit': '20'})
          : Uri.parse(
              '$libria/api/v1/app/search/releases',
            ).replace(queryParameters: {'query': query});
    case Source.vost:
      final args = {...pages, 'quantity': '20'};
      uri = Uri.parse('$vost/last').replace(queryParameters: args);
      if (query.isNotEmpty) {
        uri = Uri.parse('$vost/search');
        body = Uri(queryParameters: {...args, 'name': query}).query;
      }
    case Source.shiki:
      uri = Uri.parse('$shiki/api/animes').replace(
        queryParameters: {
          'limit': '20',
          'censored': 'true',
          if (query.isEmpty || order != 'popularity') 'order': order,
          if (genre != null && genreIds.containsKey(genre))
            'genre': '${genreIds[genre]}',
          if (status != null) 'status': status,
          if (movies) 'kind': 'movie',
          if (season != null) 'season': season,
          if (minScore != null || rated) 'score': (minScore ?? 9).toString(),
          ...pages,
          if (query.isNotEmpty) 'search': query,
        },
      );
    case Source.list:
      uri = Uri.https('graphql.anilist.co', '/');
      body = jsonEncode({
        'query': graph,
        'variables': {'page': page, if (query.isNotEmpty) 'search': query},
      });
  }
  try {
    final req = await client.openUrl(body == null ? 'GET' : 'POST', uri);
    req.headers.set('Accept', 'application/json');
    if (body != null) {
      req.headers.contentType = s == Source.list
          ? ContentType.json
          : ContentType('application', 'x-www-form-urlencoded');
      req.add(utf8.encode(body));
    }
    final res = await req.close();
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    final result = parse(s, jsonDecode(await utf8.decoder.bind(res).join()));
    if (s == Source.shiki && result.isNotEmpty) {
      await enhance(result);
      result.removeWhere((v) => v['excluded'] == true);
    }
    return result;
  } finally {
    client.close(force: true);
  }
}

List<Json> parse(Source s, dynamic raw) {
  if (raw is Map &&
      (raw['errors'] != null || raw['state']?['status'] == 'error'))
    throw const FormatException();
  final List rows = s == Source.list
      ? raw['data']['Page']['media']
      : raw is List
      ? raw
      : raw['data'];
  return [
    for (final Json r in rows)
      if (animeRecord(r) &&
          r['age_rating']?['is_adult'] != true &&
          !['rx', 'r_plus'].contains(r['rating']) &&
          !RegExp(
            'хентай|hentai|эротика|18\\+',
            caseSensitive: false,
          ).hasMatch(r['genre'] ?? ''))
        normalize(s, r),
  ];
}

Json normalize(Source s, Json r) {
  String title, photo;
  dynamic year = r['year'],
      count = r['episodes'],
      score,
      info = r['description'];
  switch (s) {
    case Source.libria:
      title = r['name']['main'];
      photo = r['poster']?['src'] == null
          ? ''
          : Uri.parse(libria).resolve(r['poster']['src']).toString();
      count = r['episodes_total'];
      score = r['rating']?['average'];
    case Source.vost:
      title = r['title'];
      photo = r['urlImage'] ?? r['urlImagePreview'] ?? '';
    case Source.shiki:
      title = (r['russian'] ?? '').isEmpty ? r['name'] : r['russian'];
      photo = r['image']?['original'] == null
          ? ''
          : Uri.parse(shiki).resolve(r['image']?['original'] ?? '').toString();
      year = r['aired_on']?.split('-').first;
      score = r['score'];
      info = r['description'];
    case Source.list:
      title =
          r['title']['romaji'] ?? r['title']['english'] ?? r['title']['native'];
      photo = r['coverImage']?['extraLarge'] ?? r['coverImage']?['large'] ?? '';
      year = r['seasonYear'];
      score = (r['averageScore'] as num?)?.toDouble();
      if (score != null) score = score / 10;
  }
  final covers = r['background_covers'];
  final wide = covers is List && covers.isNotEmpty ? covers.first : covers;
  final panorama = wide is Map ? wide['src'] ?? wide['preview'] : null;
  int? total = int.tryParse('$count');
  int? broadcast = int.tryParse('${r["episodesAired"] ?? r["episodes_aired"]}');

  String? statusLabel;
  if (s == Source.vost) {
    final match = RegExp(
      r'\[(?:\d+[-–])?(\d+)\s+из\s+(\d+|\?+)',
    ).firstMatch(title);
    if (match != null) {
      final aired = int.parse(match[1]!);
      total = int.tryParse(match[2]!);
      statusLabel = aired == 0
          ? 'Не вышел'
          : total == null || aired < total
          ? 'Онгоинг'
          : 'Вышел';
      broadcast = aired;
    }
  } else if (['anons', 'NOT_YET_RELEASED'].contains(r['status'])) {
    statusLabel = 'Не вышел';
  } else if (r['is_ongoing'] == true ||
      ['ongoing', 'RELEASING'].contains(r['status'])) {
    statusLabel = 'Онгоинг';
  } else if (r['is_ongoing'] == false ||
      ['released', 'FINISHED'].contains(r['status'])) {
    statusLabel = 'Вышел';
  }
  return {
    if (total != null && total > 0) 'episodeCount': total,
    if (broadcast != null && broadcast > 0) 'aired': broadcast,
    if (statusLabel != null) 'statusLabel': statusLabel,
    if (s == Source.libria &&
        r['shikimori'] is Map &&
        r['shikimori']['id'] != null)
      'sid': '${r['shikimori']['id']}',
    'key': '${s.name}:${r["id"]}',
    'source': labels[s.index],
    if (s == Source.libria && r['age_rating'] is Map)
      'age': r['age_rating']['label'] ?? r['age_rating']['value'],
    if (s == Source.list && r['idMal'] != null) 'sid': '${r["idMal"]}',
    if (s == Source.shiki && r['rating'] is String) 'rating': r['rating'],
    'title': title,
    if (s == Source.libria &&
        panorama is String &&
        panorama.startsWith('/storage/'))
      'wide': Uri.parse(libria).resolve(panorama).toString(),
    'photo': photo
        .replaceFirst('http://', 'https://')
        .replaceFirst(
          'https://shikimori.io/uploads/poster/',
          'https://img.shikiimg.com/uploads/poster/',
        ),
    if (s == Source.list) 'backup': r['coverImage']?['large'],
    if (s == Source.vost) 'backup': r['urlImagePreview'],
    if (s == Source.libria && r['poster']?['optimized']?['src'] != null)
      'backup': Uri.parse(
        libria,
      ).resolve(r['poster']['optimized']['src']).toString(),
    if (s == Source.libria && r['poster']?['thumbnail'] != null)
      'small': Uri.parse(libria).resolve(r['poster']['thumbnail']).toString(),
    if (s == Source.shiki) 'small': r['poster']?['mainUrl'],
    if (s == Source.shiki && r['airedOn'] != null)
      'premiere': premiere(r['airedOn']),
    'year': year?.toString() ?? '',
    'score': double.tryParse('$score') ?? 0.0,
    'format':
        (r['kind'] ??
                r['format'] ??
                (r['type'] is Map ? r['type']['value'] : r['type']) ??
                '')
            .toString()
            .toUpperCase(),
    'ongoing':
        r['is_ongoing'] == true ||
        ['ongoing', 'RELEASING'].contains(r['status']),
    'alt': s == Source.libria
        ? r['name']['english']
        : s == Source.shiki
        ? r['name']
        : s == Source.list
        ? r['title']['native']
        : null,
    'genres': r['genres'] is List
        ? [for (final g in r['genres']) g is Map ? g['name'] : g]
        : (r['genre'] ?? '')
              .toString()
              .split(', ')
              .where((v) => v.isNotEmpty)
              .toList(),
    'meta': [
      if (year != null) '$year',
      if (count != null && count != 0) '$count эп.',
    ].join('  ·  '),
    'info': '${info ?? ""}'.replaceAll(RegExp(r'<[^>]*>'), ' ').trim(),
  };
}

bool playable(Json item) => RegExp(r'^(libria|vost):').hasMatch(item['key']);
Map<String, (int, int)> episodeCuts(Map row) {
  final result = <String, (int, int)>{};
  for (final e in const {'opening': 'опенинг', 'ending': 'эндинг'}.entries) {
    final mark = row[e.key] ?? row['markers']?[e.key];
    if (mark is! Map) continue;
    final a = mark['start'], b = mark['stop'] ?? mark['end'];
    if (a is num && b is num && a >= 0 && b > a)
      result[e.value] = (a.floor(), b.ceil());
  }
  return result;
}

final _number = RegExp(r'\d+(?:\.\d+)?');
String? episodeNumber(Episode episode) =>
    _number.firstMatch(episode.name)?.group(0);

final _indexes = Expando<Map<String, int>>();
int matchingEpisode(List<Episode> parts, Episode target) {
  final number = episodeNumber(target);
  if (number == null) return -1;
  final index = _indexes[parts] ??= _indexEpisodes(parts);
  return index[number] ?? -1;
}

Map<String, int> _indexEpisodes(List<Episode> parts) {
  final result = <String, int>{};
  for (final (i, episode) in parts.indexed) {
    final key = episodeNumber(episode);
    if (key != null) result[key] = result.containsKey(key) ? -1 : i;
  }
  return result;
}

final episodeInfo = Expando<Json>();
typedef Episode = ({
  Map<String, (int, int)> cuts,
  String name,
  String? still,
  Map<String, Uri> streams,
});

class Unavailable implements Exception {
  final String reason;
  const Unavailable(this.reason);
}

Future<List<Episode>> episodes(Json item) async {
  final id = int.parse(item['key'].split(':').last);
  final isVost = item['key'].startsWith('vost:');
  final client = HttpClient();
  try {
    final req = isVost
        ? await client.postUrl(Uri.parse('$vost/playlist'))
        : await client.getUrl(Uri.parse('$libria/api/v1/anime/releases/$id'));
    if (isVost) {
      req.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
      );
      req.write('id=$id');
    }
    final res = await req.close();
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    final payload = jsonDecode(await utf8.decoder.bind(res).join());
    if (payload is Map) {
      if (payload['is_blocked_by_geo'] == true)
        throw const Unavailable('Просмотр недоступен в регионе');
      if (payload['is_blocked_by_copyrights'] == true)
        throw const Unavailable('Показ ограничен правообладателем');
    }
    return playlist(payload, isVost);
  } finally {
    client.close(force: true);
  }
}

List<Episode> playlist(dynamic raw, bool isVost) {
  if (!isVost &&
      (raw['is_blocked_by_geo'] == true ||
          raw['is_blocked_by_copyrights'] == true))
    return [];
  final List rows = isVost
      ? (raw is List ? raw : raw['data'])
      : raw['episodes'] ?? [];
  if (!isVost) rows.sort((a, b) => a['ordinal'].compareTo(b['ordinal']));
  final result = <Episode>[];
  for (final r in rows) {
    final streams = <String, Uri>{};
    for (final key
        in isVost ? ['hd', 'std'] : ['hls_720', 'hls_480', 'hls_1080']) {
      final url = Uri.tryParse(r[key] ?? '');
      if (url == null ||
          url.host.isEmpty ||
          !['http', 'https'].contains(url.scheme))
        continue;
      final quality = isVost
          ? (key == 'hd' ? 'HD' : 'SD')
          : key.substring(4) + 'p';
      streams[quality] = url.replace(scheme: 'https');
    }
    if (streams.isNotEmpty) {
      episodeInfo[streams] = {
        'name': isVost ? null : r['name'],
        'seconds': r['duration'],
        'published': r['published_at'],
      };
    }
    if (streams.isNotEmpty)
      result.add((
        name: isVost ? '${r["name"]}' : 'Серия ${r["ordinal"]}',
        cuts: episodeCuts(r),
        still: episodeStill(r['preview']),
        streams: streams,
      ));
  }
  return result;
}

const categories = [
  'Популярное',
  'Сейчас смотрят',
  'Топ за всё время',
  'Скоро выйдут',
];
const genreIds = {
  'Экшен': 1,
  'Приключения': 2,
  'Комедия': 4,
  'Детектив': 7,
  'Драма': 8,
  'Фэнтези': 10,
  'Игры': 11,
  'Исторический': 13,
  'Ужасы': 14,
  'Магия': 16,
  'Боевые искусства': 17,
  'Меха': 18,
  'Музыка': 19,
  'Пародия': 20,
  'Самураи': 21,
  'Романтика': 22,
  'Школа': 23,
  'Фантастика': 24,
  'Сёдзё': 25,
  'Сёнен': 27,
  'Космос': 29,
  'Спорт': 30,
  'Супер сила': 31,
  'Вампиры': 32,
  'Повседневность': 36,
  'Сверхъестественное': 37,
  'Военное': 38,
  'Полиция': 39,
  'Психологическое': 40,
  'Триллер': 41,
  'Сэйнэн': 42,
};
const discoveryQuery =
    r'''{popular:animes(limit:12,order:popularity,censored:true){...Card} watching:animes(limit:20,order:popularity,status:"ongoing",censored:true){...Card statusesStats{status count}} best:animes(limit:12,order:ranked,censored:true){...Card} soon:animes(limit:12,order:popularity,status:"anons",censored:true){...Card}} fragment Card on Anime{ id name russian kind status score episodes episodesAired airedOn{year month day} poster{originalUrl mainUrl} genres{russian} description}''';
List<List<Json>> parseDiscovery(Json data) {
  final groups = <List<Json>>[];
  for (final name in ['popular', 'watching', 'best', 'soon']) {
    final rows = <Json>[];
    for (final r in data[name] ?? []) {
      if (!animeRecord(r)) continue;
      final item = normalize(Source.shiki, {
        ...r,
        'image': {'original': r['poster']?['originalUrl']},
        'aired_on': r['airedOn']?['year']?.toString(),
        'genres': [for (final g in r['genres'] ?? []) g['russian'] ?? ''],
      });
      item['info'] = (r['description'] ?? '').toString().replaceAll(
        RegExp(r'\[.*?\]'),
        '',
      );
      item['viewers'] = 0;
      for (final v in r['statusesStats'] ?? []) {
        if (v['status'] == 'watching') item['viewers'] = v['count'] ?? 0;
      }
      rows.add(item);
    }
    if (name == 'watching')
      rows.sort((a, b) => b['viewers'].compareTo(a['viewers']));
    groups.add(rows);
  }
  return groups;
}

Future<List<List<Json>>> discover() async =>
    parseDiscovery(await shikiGraph(discoveryQuery));

Future<Json> shikiGraph(String document) async {
  final client = HttpClient()..userAgent = 'AniLux/2.8 (Android)';
  try {
    final req = await client.postUrl(Uri.parse('$shiki/api/graphql'));
    req.headers.contentType = ContentType.json;
    req.add(utf8.encode(jsonEncode({'query': document})));
    final res = await req.close();
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    return jsonDecode(await utf8.decoder.bind(res).join())['data'] as Json;
  } finally {
    client.close(force: true);
  }
}

String premiere(Json date) {
  final y = date['year'], m = date['month'], d = date['day'];
  if (y == null) return 'Дата уточняется';
  if (m == null) return '$y';
  const months = [
    'янв',
    'фев',
    'мар',
    'апр',
    'май',
    'июн',
    'июл',
    'авг',
    'сен',
    'окт',
    'ноя',
    'дек',
  ];
  return '${d == null ? "" : "$d "}${months[m - 1]} $y';
}

Future<void> enhance(List<Json> rows) async {
  final ids = rows
      .map((r) => r['key'].toString().split(':').last)
      .where((k) => int.tryParse(k) != null)
      .join(',');
  if (ids.isEmpty) return;
  try {
    final data = await shikiGraph(
      '{animes(ids:"$ids",limit:50,censored:true){id duration rating synonyms japanese studios{name} genres{russian} poster{originalUrl mainUrl} airedOn{year month day} }}',
    ).timeout(const Duration(seconds: 4));
    for (final r in data['animes']) {
      final row = rows.where((v) => v['key'] == 'shiki:${r["id"]}').firstOrNull;
      if (row == null) continue;
      if (!animeRecord(r)) {
        row['excluded'] = true;
        continue;
      }
      row['aliases'] = [r['japanese'], ...?r['synonyms']];
      row['duration'] = r['duration'];
      row['rating'] = r['rating'];
      row['studios'] = [for (final g in r['studios'] ?? []) g['name']];
      row['genres'] = [for (final g in r['genres'] ?? []) g['russian']];
      if (r['poster']?['originalUrl'] != null) {
        row['backup'] = row['photo'];
        row['photo'] = r['poster']['originalUrl'];
        row['small'] = r['poster']['mainUrl'];
      }
      if (r['airedOn'] != null) row['premiere'] = premiere(r['airedOn']);
    }
  } catch (_) {
    /* REST poster remains available. */
  }
}

String seasonOf(DateTime date) =>
    '${['winter', 'spring', 'summer', 'fall'][(date.month - 1) ~/ 3]}_${date.year}';
Future<List<Json>> premieres() async {
  final data = await shikiGraph(
    '{popular:animes(limit:16,season:"${seasonOf(DateTime.now())}",order:aired_on,status:"ongoing,released",censored:true){id name russian kind status score episodes episodesAired airedOn{year month day} poster{originalUrl mainUrl}  genres{russian} description}}',
  );
  return parseDiscovery(data).first;
}

List<Json> mixReleases(List<List<Json>> sources) {
  final seen = <String>{};
  final result = <Json>[];
  for (int i = 0; sources.any((list) => i < list.length); i++) {
    for (final list in sources) {
      if (i >= list.length) continue;
      final item = list[i];
      if (seen.add(item['key']) && !result.any((v) => sameRelease(item, v)))
        result.add(item);
    }
  }
  return result;
}

bool sameRelease(Json a, Json b) {
  final x = sid(a), y = sid(b);
  if (x != null && y != null && x != y) return false;
  final ay = int.tryParse('${a["year"]}'), by = int.tryParse('${b["year"]}');
  if (ay != null && by != null && ay != by) return false;
  final sa = seasonNumber(a), sb = seasonNumber(b);
  if (sa != null && sb != null && sa != sb) return false;
  bool film(Json v) => const [
    'MOVIE',
    'ФИЛЬМ',
    'ПОЛНОМЕТРАЖНЫЙ ФИЛЬМ',
    'ПОЛНОМЕТРАЖНЫЙ',
  ].contains(v['format']);
  if ((a['format'] ?? '') != '' &&
      (b['format'] ?? '') != '' &&
      film(a) != film(b))
    return false;
  if (x != null && x == y) return true;
  if ((sa ?? 1) != (sb ?? 1)) return false;

  String clean(String s) => s
      .replaceFirst(RegExp(r'\s*\[[^\]]*\]$'), '')
      .toLowerCase()
      .replaceAll('ё', 'е')
      .replaceAll(RegExp(r'[^a-zа-я0-9]'), '');
  Set<String> names(Json r) =>
      [r['title'], r['alt'], ...?(r['aliases'] as List?)]
          .whereType<String>()
          .expand((v) => v.split(' / '))
          .map(clean)
          .where((v) => v.isNotEmpty)
          .toSet();
  return RegExp(r'^\d{4}$').hasMatch('${a['year']}') &&
      a['year'] == b['year'] &&
      names(a).intersection(names(b)).isNotEmpty;
}

typedef Release = ({Json item, List<Episode> parts});
Future<Release?> resolveRelease(Json item) async {
  Future<Release?> attempt(Source s) async {
    try {
      final matched = playable(item) ? item : await findTitle(item, s);
      final choices = [if (matched != null) matched];
      if (choices.length != 1) return null;
      final parts = await episodes(
        choices.single,
      ).timeout(const Duration(seconds: 12));
      if (parts.isNotEmpty) return (item: choices.single, parts: parts);
    } catch (_) {}
    return null;
  }

  if (playable(item)) return attempt(Source.libria);
  final vostResult = attempt(Source.vost);
  return await attempt(Source.libria) ?? await vostResult;
}

Future<Json?> byReleaseKey(String key) async {
  if (!RegExp(r'^(vost|libria):[0-9]+$').hasMatch(key)) return null;
  final client = HttpClient();
  try {
    final id = key.split(':').last;
    final isVost = key.startsWith('vost:');
    final req = isVost
        ? await client.postUrl(Uri.parse('$vost/info'))
        : await client.getUrl(Uri.parse('$libria/api/v1/anime/releases/$id'));
    if (isVost) {
      req.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
      );
      req.write('id=$id');
    }
    final res = await req.close();
    if (res.statusCode != 200) return null;
    final raw = jsonDecode(await utf8.decoder.bind(res).join());
    final rows = parse(
      isVost ? Source.vost : Source.libria,
      isVost ? raw : [raw],
    );
    return rows.where((r) => r['key'] == key).firstOrNull;
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

List<Json> featured(List<List<Json>> sources, List<Json> popular) {
  final rows = mixReleases(
    sources,
  ).where((r) => playable(r) && (r['photo'] ?? '').isNotEmpty).toList();
  final result = <Json>[];
  for (final title in popular) {
    final matches = rows.where((r) => sameRelease(title, r));
    if (matches.isNotEmpty && !result.contains(matches.first))
      result.add(matches.first);
  }
  for (final r in rows) {
    if (result.length >= 8) break;
    if (!result.any((v) => v['key'] == r['key'] || sameRelease(r, v)))
      result.add(r);
  }
  return result.take(8).toList();
}

String? episodeStill(dynamic value) {
  final path = value is Map ? value['src'] ?? value['thumbnail'] : value;
  if (path is! String || path.isEmpty) return null;
  final u = Uri.tryParse(path);
  if (u == null) return null;
  if (path.startsWith('/') && !path.startsWith('//'))
    return Uri.parse(libria).resolve(path).toString();
  if (u.host.isEmpty || !['https', 'http'].contains(u.scheme)) return null;
  return u.replace(scheme: 'https').toString();
}

String titleOnly(Json item) => item['title']
    .toString()
    .split(' / ')
    .first
    .replaceFirst(RegExp(r'\s*\[[0-9]+[^\]]*\]$'), '')
    .trim();
String genresLabel(Json item) => ((item['genres'] as List?) ?? [])
    .whereType<String>()
    .where((g) => g.trim().isNotEmpty)
    .take(2)
    .join('  ·  ');
String? sid(Json item) => item['key'].toString().startsWith('shiki:')
    ? item['key'].split(':').last
    : item['sid']?.toString();
Future<Json?> findTitle(Json item, Source source, {bool report = false}) async {
  if (item['key'].toString().startsWith('${source.name}:')) return item;
  try {
    for (final term in {
      titleOnly(item),
      if (item['alt'] is String) item['alt'] as String,
    }.where((v) => v.isNotEmpty)) {
      final rows = await fetch(
        source,
        term,
        1,
      ).timeout(const Duration(seconds: 9));
      final found = rows.where((r) => sameRelease(item, r)).toList();
      if (found.length == 1) return found.first;
    }
  } catch (_) {
    if (report) rethrow;
  }
  return null;
}

// Share in-flight public metadata across title and player. Never cache user data.
final _titles = <String, (DateTime, Future<Json>)>{};

Future<Json> credits(Json item) {
  final key = sid(item) == null ? item['key'] : 'shiki:${sid(item)}';
  if (key is! String) return _fetchCredits(item);
  final now = DateTime.now();
  final hit = _titles.remove(key);
  if (hit != null && now.isBefore(hit.$1)) {
    _titles[key] = hit;
    return hit.$2;
  }
  if (_titles.length >= 16) _titles.remove(_titles.keys.first);
  final request = _fetchCredits(item);
  _titles[key] = (now.add(const Duration(minutes: 5)), request);
  request.then((data) {
    if (data.isEmpty && identical(_titles[key]?.$2, request)) {
      _titles.remove(key);
    }
  });
  return request;
}

Future<Json> _fetchCredits(Json item) async {
  try {
    final id = sid(item) ?? sid(await findTitle(item, Source.shiki) ?? {});
    if (id == null || int.tryParse(id) == null) return {};
    final data = await shikiGraph(
      '{animes(ids:"$id",censored:true){id name russian japanese airedOn{year month day} description rating episodes episodesAired duration status studios{id name imageUrl} genres{russian} screenshots{originalUrl x332Url} characterRoles{rolesEn character{id name russian poster{mainUrl}}} personRoles{rolesRu person{id russian name poster{mainUrl} url}} related{relationRu anime{id name russian kind status rating episodes airedOn{year month day} poster{originalUrl mainUrl}}}}}',
    ).timeout(const Duration(seconds: 8));
    final Json row = data['animes'].first;
    return {
      ...row,
      'sid': id,
      'companies': row['studios'],
      'info': row['description'],
      'crew': production(row['personRoles'] ?? []),
      'studios': [for (final v in row['studios'] ?? []) v['name']],
    };
  } catch (_) {
    return {};
  }
}

int? seasonNumber(Json r) {
  final m = RegExp(
    r'(?:сезон|season)\s*(\d+)|(\d+)(?:-й|nd|rd|th)?\s*(?:сезон|season)',
    caseSensitive: false,
  ).firstMatch('${r["title"]} ${r["alt"] ?? ""}');
  return m == null ? null : int.tryParse(m[1] ?? m[2]!);
}

bool animeRecord(Json r) {
  final kind =
      (r['kind'] ??
              r['format'] ??
              (r['type'] is Map ? r['type']['value'] : r['type']) ??
              '')
          .toString()
          .toLowerCase();
  if (r['isAdult'] == true ||
      ['rx', 'r_plus'].contains(r['rating']) ||
      r['isAnime'] == false)
    return false;
  if (kind.isNotEmpty &&
      !const {
        'tv',
        'tv_short',
        'tv_special',
        'special',
        'movie',
        'ova',
        'ona',
        'oav',
        'тв',
        'тв-спешл',
        'спешл',
        'фильм',
        'полнометражный фильм',
        'полнометражный',
        'сериал',
        'web',
        'спецвыпуск',
        'специальный выпуск',
      }.contains(kind))
    return false;
  final tags = [
    r['genre'],
    r['genres'],
    r['tags'],
    r['category'],
    r['mediaType'],
    r['title'],
    r['russian'],
    r['name'],
  ].join(' ');
  return !RegExp(
    r'live[ -]?action|documentary|документальн|дорама|игровой фильм|реалити-шоу|телепередача|motion comic',
    caseSensitive: false,
  ).hasMatch(tags);
}

Future<List<Json>> verifiedFeed(List<Json> rows) async {
  final ids = rows
      .map(sid)
      .whereType<String>()
      .where((x) => int.tryParse(x) != null)
      .toSet();
  final verified = <Json>[];
  if (ids.isNotEmpty) {
    try {
      final data = await shikiGraph(
        '{animes(ids:"${ids.join(",")}",limit:50,censored:true){id name russian kind rating status episodes episodesAired score airedOn{year} genres{russian}}}',
      ).timeout(const Duration(seconds: 7));
      for (final a in parseDiscovery({'popular': data['animes']}).first) {
        final r = rows
            .where((v) => sid(v) == sid(a) && sameRelease(v, a))
            .firstOrNull;
        if (r != null) verified.add(verifiedRelease(r, a));
      }
    } catch (_) {}
  }
  // Unlinked providers must match a unique anime by title, year and format.
  final pending = rows
      .where((r) => sid(r) == null && animeRecord(r) && titleOnly(r).isNotEmpty)
      .toList();
  for (int start = 0; start < pending.length; start += 6) {
    final batch = pending.skip(start).take(6).toList();
    final fields = [
      for (final (i, v) in batch.indexed)
        'q$i:animes(search:${jsonEncode(titleOnly(v))},limit:5,censored:true){id name russian kind rating status episodes episodesAired score airedOn{year} genres{russian}}',
    ];
    try {
      final data = await shikiGraph(
        '{${fields.join(" ")}}',
      ).timeout(const Duration(seconds: 6));
      for (final (i, v) in batch.indexed) {
        final found = parseDiscovery({
          'popular': data['q$i'],
        }).first.where((a) => sameRelease(a, v)).toList();
        if (found.length == 1) verified.add(verifiedRelease(v, found.single));
      }
    } catch (_) {
      break;
    }
  }
  final byKey = {for (final v in verified) v['key']: v};
  return [
    for (final v in rows)
      if (byKey.containsKey(v['key'])) byKey[v['key']]!,
  ];
}

List<Json> production(List source) {
  const priority = [
    'Автор оригинала',
    'Режиссёр',
    'Сценарист',
    'Композитор',
    'Музыка',
    'Сценарий',
    'Дизайн персонажей',
    'Дизайнер персонажей',
  ];
  final people = <String, Json>{};
  final duties = <String, Set<String>>{};
  for (final row in source.whereType<Json>()) {
    final p = row['person'];
    if (p is! Json || p['id'] == null) continue;
    final id = p['id'].toString();
    people[id] = p;
    (duties[id] ??= <String>{}).addAll(
      (row['rolesRu'] as List? ?? []).whereType<String>().where(
        (s) => s.trim().isNotEmpty,
      ),
    );
  }
  int rank(String id) {
    final i = priority.indexWhere(duties[id]!.contains);
    return i < 0 ? priority.length : i;
  }

  final keys = people.keys.toList()..sort((a, b) => rank(a).compareTo(rank(b)));
  return [
    for (final id in keys) {...people[id]!, 'job': duties[id]!.join(' · ')},
  ];
}

// Reference bands for international ratings, not a local certification.
String? ageBand(Object? value) {
  final code = value?.toString().trim().toLowerCase().replaceAll('-', '_');
  if (code == null) return null;
  final age = RegExp(r'^(0|6|7|12|13|14|16|17|18)\+?$').firstMatch(code);
  if (age != null) return '${age[1]}+';
  return const {
    'g': '0+',
    'pg': '6+',
    'pg_13': '13+',
    'pg13': '13+',
    'r': '17+',
    'r_plus': '18+',
    'rx': '18+',
  }[code];
}

int? openingTarget((int, int)? mark, int position, int duration) {
  if (position < 0 || duration <= 0) return null;
  if (mark != null &&
      mark.$1 >= 0 &&
      mark.$2 > mark.$1 &&
      mark.$2 <= duration) {
    return position >= mark.$1 && position < mark.$2 ? mark.$2 : null;
  }
  return duration - position > 90 ? position + 90 : null;
}

Json verifiedRelease(Json stream, Json anime) => {
  ...stream,
  'sid': sid(anime),
  'genres': anime['genres'],
  'verified': true,
  for (final key in [
    'episodeCount',
    'aired',
    'statusLabel',
    'ongoing',
    'rating',
  ])
    if (anime[key] != null) key: anime[key],
};

String? episodeLabel(Json row) {
  final aired = int.tryParse('${row["aired"]}') ?? 0;
  final total = int.tryParse('${row["episodeCount"]}') ?? 0;
  if (aired > 0 &&
      (row['statusLabel'] == 'Онгоинг' ||
          row['ongoing'] == true ||
          total == 0)) {
    return total >= aired ? 'Вышло $aired из $total' : 'Вышло $aired сер.';
  }
  return total > 0 ? '$total сер.' : null;
}
