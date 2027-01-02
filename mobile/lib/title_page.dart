import 'bubble.dart' show Bubble;
import 'library.dart';
import 'package:flutter/material.dart';
import 'reel.dart' show shot;
import 'account.dart';
import 'catalog.dart';
import 'design.dart';
import 'member.dart';
import 'player.dart';
import 'talk.dart';

class TitleData {
  final Json item;
  TitleData(this.item);
  late final info = metadata();
  Future<Json> metadata() async {
    final details = await credits(item);
    if (russian(details['info']) == null && russian(item['info']) == null) {
      for (final r in await voices) {
        final desc = russian(r.item['info']);
        if (desc != null) return {...details, 'info': desc};
      }
    }
    return details;
  }

  late final voices = loadVoices();
  final errors = <String>{};
  Future<List<Release>> loadVoices() async {
    Future<Release?> load(Source source) async {
      try {
        final r = await findTitle(item, source, report: true);
        if (r == null) return null;
        _matched.add(r['key']);
        final parts = await episodes(r).timeout(const Duration(seconds: 14));
        if (parts.isEmpty) return null;
        return (item: r, parts: parts);
      } on Unavailable catch (e) {
        errors.add(e.reason);
      } catch (_) {
        errors.add('${labels[source.index]} временно не отвечает');
      }
      return null;
    }

    final all = await Future.wait([load(Source.libria), load(Source.vost)]);
    return all.whereType<Release>().toList();
  }

  Future<Json> react(String work, bool? desired) async =>
      await db.rpc('ani_react', params: {'work': work, 'desired': desired});
  final _matched = <String>{};
  late final _list = findTitle(
    item,
    Source.list,
  ).timeout(const Duration(seconds: 6), onTimeout: () => null);
  Future<Json> stats() async {
    final list = await _list;

    final keys = {
      item['key'],
      for (final r in await voices) r.item['key'],
      ..._matched,
      if (list != null) list['key'],
      if ((await info)['sid'] != null) 'shiki:${(await info)["sid"]}',
    };
    return await db
        .rpc('ani_audience', params: {'ids': keys.toList()})
        .timeout(const Duration(seconds: 10));
  }
}

String? frameFor(List<Release> choices, int voice, int i) {
  final parts = choices[voice].parts;
  if (parts[i].still != null) return parts[i].still;
  for (final other in choices) {
    if (identical(other.parts, parts)) continue;
    final j = matchingEpisode(other.parts, parts[i]);
    if (j >= 0 && other.parts[j].still != null) return other.parts[j].still;
  }
  return null;
}

String? russian(dynamic raw) {
  if (raw is! String || !RegExp('[А-Яа-яЁё]').hasMatch(raw)) return null;
  return raw
      .replaceAll(RegExp(r'<br\s*/?>|</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'\[[^\]]*\]|<[^>]*>'), '')
      .replaceAll(RegExp(r'[\[\]]'), '')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .replaceAll('&quot;', '"')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .trim();
}

int airedCount(Json item, Json info) {
  if (info['status'] == 'anons' || item['statusLabel'] == 'Не вышел') return 0;
  final count = info['status'] == 'released' || item['statusLabel'] == 'Вышел'
      ? info['episodes'] ?? item['episodeCount']
      : info['episodesAired'] ?? item['aired'];
  return int.tryParse('$count') ?? 0;
}

class TitlePanel extends StatefulWidget {
  final TitleData data;
  final ValueChanged<Json> onPlay;
  final Library? lib;
  final bool episodesOnly;
  const TitlePanel(
    this.data, {
    required this.onPlay,
    this.lib,
    this.episodesOnly = false,
    super.key,
  });
  @override
  State<TitlePanel> createState() => _TitlePanel();
}

class _TitlePanel extends State<TitlePanel> {
  int voice = 0, page = 0;
  late var data = widget.data;
  bool compact = false, reverse = false;
  late bool hide =
      widget.lib?.p.getBool(widget.lib!.key('hideFrames')) ?? false;
  int? selected;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!widget.episodesOnly)
        FutureBuilder<Json>(
          future: data.info,
          builder: (_, s) => Text(russian(s.data?['info']) ?? ''),
        ),
      const Text('Озвучка и серии', style: heading),
      const SizedBox(height: 10),
      FutureBuilder<List<Release>>(
        future: data.voices,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done)
            return const LinearProgressIndicator();
          final choices = snap.data ?? [];
          if (choices.isEmpty)
            return FutureBuilder<Json>(
              future: data.info,
              builder: (_, s) {
                final info = s.data ?? {};
                final n = airedCount(data.item, info);
                final planned =
                    info['status'] == 'anons' ||
                    data.item['statusLabel'] == 'Не вышел';
                return Column(
                  children: [
                    Text(
                      [
                        if (planned) 'Премьера ещё не состоялась',
                        ...data.errors,
                        if (!planned && data.errors.isEmpty)
                          'Озвучка пока не найдена',
                      ].join('\n'),
                      style: secondaryLabel,
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() {
                        data = TitleData(data.item);
                        voice = page = 0;
                        selected = null;
                      }),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Проверить ещё раз'),
                    ),
                    if (n > 0) ...[
                      Text('Вышло серий · $n'),
                      if (n > 25)
                        DropdownButton<int>(
                          value: page,
                          items: [
                            for (int i = 0; i * 25 < n; i++)
                              DropdownMenuItem(
                                value: i,
                                child: Text(
                                  '${i * 25 + 1} – ${(i * 25 + 25).clamp(1, n)}',
                                ),
                              ),
                          ],
                          onChanged: (v) => setState(() => page = v ?? 0),
                        ),
                      for (int i = page * 25; i < n && i < page * 25 + 25; i++)
                        ListTile(
                          leading: const Icon(Icons.movie_outlined),
                          title: Text('Серия ${i + 1}'),
                          subtitle: const Text(
                            'Вышла · нет подтверждённого потока',
                          ),
                        ),
                    ],
                  ],
                );
              },
            );
          final l = widget.lib;
          final pref = l?.p.getString(l.key('voice'));
          voice =
              selected ?? choices.indexWhere((v) => v.item['source'] == pref);
          if (voice < 0) voice = 0;
          final release = choices[voice], parts = release.parts;
          final start = (l?.p.getInt(l.key('last:${release.item['key']}')) ?? 0)
              .clamp(0, parts.length - 1);
          final ordered = reverse
              ? parts.indexed.toList().reversed
              : parts.indexed;
          Future<void> play(int? i) async {
            widget.onPlay(release.item);
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Player(
                  release.item,
                  parts,
                  initialEpisode: i,
                  options: choices,
                  details: data.info,
                ),
              ),
            );
            if (mounted) setState(() {});
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final (i, r) in choices.indexed)
                    ChoiceChip(
                      label: Text(r.item['source']),
                      selected: voice == i,
                      selectedColor: const Color(0xff2259ad),
                      onSelected: (_) => setState(() {
                        selected = i;
                        l?.p.setString(
                          l.key('voice'),
                          choices[i].item['source'],
                        );
                        page = 0;
                      }),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: FilledButton.icon(
                  onPressed: () => play(null),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Смотреть с места остановки'),
                ),
              ),
              Text(
                'Русская озвучка · ${parts.length} сер. · Субтитры из файла',
                style: secondaryLabel,
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Сетка или список',
                    onPressed: () => setState(() => compact = !compact),
                    icon: Icon(compact ? Icons.view_list : Icons.grid_view),
                  ),
                  IconButton(
                    tooltip: reverse ? 'С первой серии' : 'С последней серии',
                    onPressed: () => setState(() {
                      reverse = !reverse;
                      page = 0;
                    }),
                    icon: Icon(
                      reverse ? Icons.arrow_upward : Icons.arrow_downward,
                    ),
                  ),
                  IconButton(
                    tooltip: hide ? 'Показать кадры' : 'Скрыть спойлеры',
                    onPressed: () => setState(() {
                      hide = !hide;
                      l?.p.setBool(l.key('hideFrames'), hide);
                    }),
                    icon: Icon(hide ? Icons.visibility_off : Icons.visibility),
                  ),
                  TextButton(
                    onPressed: () => setState(
                      () => page =
                          (reverse ? parts.length - 1 - start : start) ~/ 10,
                    ),
                    child: Text('К серии ${start + 1}'),
                  ),
                ],
              ),
              if (parts.length > 10)
                DropdownButton<int>(
                  value: page,
                  items: [
                    for (int n = 0; n * 10 < parts.length; n++)
                      DropdownMenuItem(
                        value: n,
                        child: Text(
                          'Серии ${n * 10 + 1} – ${((n + 1) * 10).clamp(1, parts.length)}',
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => page = v ?? 0),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (i, p) in ordered.skip(page * 10).take(10))
                    Builder(
                      builder: (_) {
                        final key = '${release.item["key"]}:${p.name}';
                        final meta = episodeInfo[p.streams];
                        final pos = l?.p.getInt(l.key(key)) ?? 0;
                        final runtime =
                            l?.p.getInt(l.key('runtime:$key')) ??
                            meta?['seconds'] ??
                            0;
                        final done = l?.p.getInt(l.key('watched:$key')) == 1;
                        final date = DateTime.tryParse(
                          meta?['published'] ?? '',
                        )?.toLocal();
                        final info = [
                          if (runtime is num && runtime > 0)
                            '${(runtime / 60).ceil()} мин',
                          if (date != null)
                            'В озвучке с ${date.day}.${date.month}.${date.year}',
                          if (done)
                            'Просмотрено'
                          else if (pos > 0 && runtime > 0)
                            '${(100 * pos / runtime).round()}%'
                          else if (date != null &&
                              DateTime.now().difference(date).inDays >= 0 &&
                              DateTime.now().difference(date).inDays < 7)
                            'Новая серия',
                        ].join(' · ');
                        final image = ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 96,
                            height: 54,
                            child: shot(
                              hide ? null : frameFor(choices, voice, i),
                              width: 320,
                              fallback: Stack(
                                fit: StackFit.expand,
                                children: [
                                  cover(data.item),
                                  Center(
                                    child: ColoredBox(
                                      color: Colors.black87,
                                      child: Text(
                                        ' № ${episodeNumber(p) ?? i + 1} ',
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                        return box(
                          compact
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    image,
                                    Text(p.name, style: secondaryLabel),
                                    if (done) const Icon(Icons.check, size: 14),
                                  ],
                                )
                              : Row(
                                  children: [
                                    image,
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          if (!hide &&
                                              (meta?['name'] ?? '') != '')
                                            Text(
                                              meta!['name'],
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          if (info.isNotEmpty)
                                            Text(info, style: secondaryLabel),
                                          if (runtime > 0 && pos > 0)
                                            LinearProgressIndicator(
                                              value: (pos / runtime).clamp(
                                                0.0,
                                                1.0,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.play_circle, color: ice),
                                  ],
                                ),
                          pad: 7,
                          tap: () => play(i),
                        );
                      },
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ],
  );
}

class Comments extends StatefulWidget {
  final Json item;
  const Comments(this.item, {super.key});
  @override
  State<Comments> createState() => _Comments();
}

class _Comments extends State<Comments> {
  final input = TextEditingController();
  List rows = [];
  bool newest = true, hideSpoilers = true;
  bool busy = false;
  String error = '';
  @override
  void initState() {
    super.initState();
    if (member.value['id'] != null) load();
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> load({bool send = false}) async {
    if (busy) return;
    final msg = send ? input.text.trim() : '';
    if (send && msg.isEmpty) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final data = await talk('anime', anime: widget.item['key'], msg: msg);
      if (!mounted) return;
      rows = data['rows'];
      if (send) input.clear();
    } catch (_) {
      error = 'Проверьте подключение и повторите попытку.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 20),
      const Text('Комментарии', style: heading),
      const SizedBox(height: 10),
      if (member.value['id'] == null) ...[
        const Text('Войдите, чтобы читать и оставлять комментарии'),
        const AccountButton(compact: true),
      ] else ...[
        TextField(
          controller: input,
          maxLength: 400,
          maxLines: 3,
          minLines: 1,
          enabled: !busy,
          decoration: InputDecoration(
            hintText: 'Оставить комментарий',
            suffixIcon: IconButton(
              tooltip: 'Опубликовать',
              onPressed: () => load(send: true),
              icon: const Icon(Icons.send_rounded),
            ),
          ),
        ),
        if (busy) const LinearProgressIndicator(),
        if (error.isNotEmpty)
          TextButton(onPressed: load, child: Text(error))
        else if (rows.isEmpty && !busy)
          Text('Пока нет комментариев', style: secondaryLabel),
        Wrap(
          children: [
            TextButton.icon(
              icon: const Icon(Icons.sort),
              label: Text(newest ? 'Сначала новые' : 'Сначала старые'),
              onPressed: () => setState(() => newest = !newest),
            ),
            FilterChip(
              label: const Text('Скрыть спойлеры'),
              selected: hideSpoilers,
              onSelected: (v) => setState(() => hideSpoilers = v),
            ),
          ],
        ),
        for (final r
            in (rows.toList()..sort(
                  (a, b) =>
                      ('${a['sent']}').compareTo('${b['sent']}') *
                      (newest ? -1 : 1),
                ))
                .take(20))
          if (hideSpoilers &&
              RegExp(
                r'спойлер|spoiler',
                caseSensitive: false,
              ).hasMatch(r['body'] ?? ''))
            ExpansionTile(
              title: const Text('Спойлер · показать'),
              children: [Text(r['body'])],
            )
          else
            Bubble(r, input, () => interact(context, r, message: true)),
        OutlinedButton(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Talk(
                  anime: widget.item['key'],
                  title: titleOnly(widget.item),
                ),
              ),
            );
            if (mounted) load();
          },
          child: const Text('Все комментарии и рейтинг'),
        ),
      ],
    ],
  );
}
