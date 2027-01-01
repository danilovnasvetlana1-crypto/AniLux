import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'catalog.dart';
import 'design.dart';
import 'library.dart';
import 'manga.dart';
import 'talk.dart';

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
    'reading': 2,
    'bookFav': 4,
    'books': 2,
    'ignored': -3,
  }.entries) {
    for (final r in l.rows(entry.key)) {
      final rating = l.p.getInt(l.key('score${r["key"]}'));
      final done =
          l.p.getInt(l.key('done:${r["key"]}')) == 1 ||
          r['state'] == 'Просмотрено' ||
          r['state'] == 'Прочитано';
      final value = entry.key == 'ignored'
          ? -3
          : rating != null
          ? rating - 5
          : r['state'] == 'Брошено'
          ? -4
          : done
          ? 5
          : entry.value;
      for (final genre in tags(r)) {
        scores[genre] = (scores[genre] ?? 0) + value;
      }
      if (['history', 'favorites', 'ignored'].contains(entry.key) ||
          done ||
          r['state'] == 'Брошено')
        excluded.add(r['key']);
    }
  }
  final unique = {
    for (final r in pool)
      if (!excluded.contains(r['key'])) r['key']: r,
  }.values.toList();
  int rank(Json row) => tags(row).fold<int>(0, (n, g) => n + (scores[g] ?? 0));
  unique.sort((a, b) => rank(b).compareTo(rank(a)));
  if (unique.isEmpty) return [];
  final start = cycle % unique.length;
  return [...unique.skip(start), ...unique.take(start)].take(12).toList();
}

Future<List<Json>> calendar() async {
  final List raw = await getPublic(Uri.parse('$shiki/api/calendar'));
  return [
    for (final v in raw)
      if (v['anime'] != null &&
          !['rx', 'r_plus'].contains(v['anime']['rating']) &&
          DateTime.tryParse(v['next_episode_at'] ?? '') != null)
        {
          ...normalize(Source.shiki, v['anime']),
          'date': DateTime.parse(
            v['next_episode_at'],
          ).toLocal().toString().substring(5, 16),
          'next': v['next_episode'],
        },
  ];
}

class Schedule extends StatelessWidget {
  final Future<List<Json>> data;
  final ValueChanged<Json> open;
  final bool compact;
  const Schedule(this.data, this.open, {this.compact = true, super.key});
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Json>>(
    future: data,
    builder: (_, s) {
      if (s.hasError)
        return const ListTile(
          title: Text('Расписание недоступно. Обновите главную.'),
        );
      if (!s.hasData) return const LinearProgressIndicator();
      final rows = s.requireData;
      return Column(
        children: [
          if (compact)
            ListTile(
              title: const Text('Расписание серий', style: heading),
              trailing: const Icon(Icons.calendar_month),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Расписание')),
                    body: SingleChildScrollView(
                      child: Schedule(data, open, compact: false),
                    ),
                  ),
                ),
              ),
            ),
          if (rows.isEmpty) const Text('Даты пока не объявлены'),
          for (final r in rows.take(compact ? 3 : rows.length))
            ListTile(
              onTap: () => open(r),
              leading: Text(
                r['date'].replaceAll(' ', '\n'),
                style: caption.copyWith(color: ice),
              ),
              title: Text(
                r['title'],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text('Серия ${r["next"] ?? "—"}'),
              trailing: const Icon(Icons.chevron_right),
            ),
        ],
      );
    },
  );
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
                bookTile(r, () => widget.open(r)),
            ],
          ),
  );
}
