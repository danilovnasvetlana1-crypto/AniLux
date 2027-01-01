import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'catalog.dart';
import 'design.dart';
import 'library.dart';
import 'shelves.dart';
import 'talk.dart';

String reason(Library l, Json r) {
  final genres = (r['genres'] as List? ?? [])
      .whereType<String>()
      .map((g) => g.toLowerCase())
      .toSet();
  for (final k in ['genres', 'history', 'favorites', 'saved']) {
    for (final v in l.rows(k)) {
      if ((v['genres'] as List? ?? []).any(
        (g) => genres.contains(g.toString().toLowerCase()),
      )) {
        return switch (k) {
          'genres' => 'По любимым жанрам',
          'history' => 'Вы смотрели «${titleOnly(v)}»',
          'favorites' => 'По жанрам избранного',
          _ => 'По жанрам вашего списка',
        };
      }
    }
  }
  return 'Откройте для себя';
}

List<Json> personal(Library l, List<Json> pool, int cycle) {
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
    'history': 2,
    'saved': 2,
    'favorites': 6,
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
      final duration = l.p.getInt(l.key('duration:${r["key"]}')) ?? 0;
      final pos = l.p.getInt(l.key('pos:${r["key"]}')) ?? 0;
      final boost = entry.key == 'history' && value > 0 && duration > 0
          ? (4 * pos / duration).round().clamp(0, 4)
          : 0;
      for (final genre in tags(r)) {
        scores[genre] = (scores[genre] ?? 0) + value + boost;
      }
      if (['history', 'favorites', 'ignored'].contains(entry.key) ||
          done ||
          r['state'] == 'Брошено')
        excluded.add(r['key']);
    }
  }
  final unique = {
    for (final r in pool)
      if (!excluded.contains(r['key']) &&
          l.p.getInt(l.key('done:${r['key']}')) != 1)
        r['key']: r,
  }.values.toList();
  int rank(Json row) => tags(row).fold<int>(0, (n, g) => n + (scores[g] ?? 0));
  unique.sort((a, b) => rank(b).compareTo(rank(a)));
  if (unique.isEmpty) return [];
  final start = cycle % unique.length;
  return [...unique.skip(start), ...unique.take(start)].take(12).toList();
}

class MoreInfo extends StatefulWidget {
  final Json row;
  final ValueChanged<Json> open;
  const MoreInfo(this.row, this.open, {super.key});
  @override
  State<MoreInfo> createState() => _MoreInfo();
}

class _MoreInfo extends State<MoreInfo> {
  Future<Json> load() async {
    final id =
        sid(widget.row) ?? sid(await findTitle(widget.row, Source.shiki) ?? {});
    if (id == null || int.tryParse(id) == null) return {};
    final data = await shikiGraph(
      '{animes(ids:"$id",censored:true){characterRoles{rolesEn character{name russian poster{mainUrl}}} videos{kind url} genres{id}}}',
    );
    return data['animes'].first;
  }

  late final data = load().timeout(const Duration(seconds: 12));
  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
    future: data,
    builder: (_, s) {
      if (!s.hasData || s.requireData.isEmpty) return const SizedBox.shrink();
      final r = s.requireData;
      final chars = (r['characterRoles'] as List)
          .where((e) => e['rolesEn'].contains('Main') && e['character'] != null)
          .take(6);
      final uri = (r['videos'] as List)
          .where((v) => v['kind'] == 'pv')
          .map((v) => Uri.tryParse(v['url'] ?? ''))
          .whereType<Uri>()
          .where(
            (u) =>
                u.scheme == 'https' &&
                [
                  'youtube.com',
                  'youtu.be',
                  'www.youtube.com',
                  'vk.com',
                ].contains(u.host),
          )
          .firstOrNull;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (chars.isNotEmpty) ...[
            const SizedBox(height: 15),
            const Text('Персонажи', style: heading),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final v in chars)
                    SizedBox(
                      width: 100,
                      child: Column(
                        children: [
                          if (v['character']['poster']?['mainUrl'] != null)
                            SizedBox(
                              width: 75,
                              height: 100,
                              child: cover({
                                'photo': v['character']['poster']['mainUrl'],
                              }),
                            ),
                          Text(
                            v['character']['russian'] ?? v['character']['name'],
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (uri != null)
            TextButton.icon(
              onPressed: () async {
                try {
                  if (await launchUrl(
                    uri,
                    mode: LaunchMode.externalApplication,
                  ))
                    return;
                } catch (_) {}
                if (context.mounted)
                  feedbackMessage(context, 'Не удалось открыть ссылку');
              },
              icon: const Icon(Icons.open_in_new),
              label: Text('Трейлер · ${uri.host}'),
            ),
          if ((r['genres'] as List).isNotEmpty)
            ExpansionTile(
              title: const Text('Похожие аниме'),
              children: [
                Similar(
                  r['genres'][0]['id'].toString(),
                  widget.row,
                  widget.open,
                ),
              ],
            ),
        ],
      );
    },
  );
}

class Similar extends StatefulWidget {
  final String genre;
  final Json item;
  final ValueChanged<Json> open;
  const Similar(this.genre, this.item, this.open, {super.key});
  @override
  State<Similar> createState() => _Similar();
}

class _Similar extends State<Similar> {
  late final data = fetch(
    Source.shiki,
    '',
    1,
    genre: genreIds.entries
        .where((e) => '${e.value}' == widget.genre)
        .firstOrNull
        ?.key,
  );
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Json>>(
    future: data,
    builder: (_, s) => s.hasError
        ? const Text('Подборка недоступна')
        : !s.hasData
        ? const LinearProgressIndicator()
        : Column(
            children: [
              for (final r
                  in s.requireData
                      .where((v) => !sameRelease(widget.item, v))
                      .take(5))
                animeTile(r, () => widget.open(r)),
            ],
          ),
  );
}
