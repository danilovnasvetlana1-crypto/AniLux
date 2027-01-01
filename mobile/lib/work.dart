import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'catalog.dart';
import 'design.dart';
import 'artwork.dart';
import 'title_page.dart';
import 'library.dart';
import 'member.dart';
import 'shelves.dart';
import 'talk.dart';
import 'player.dart';

import 'reel.dart';
part 'snow_gallery.dart';

String compactNumber(num n) => n < 1000
    ? '$n'
    : '${(n / (n >= 1000000 ? 1000000 : 1000)).toStringAsFixed(1).replaceFirst(RegExp(r"\.0$"), "").replaceAll(".", ",")} ${n >= 1000000 ? "млн" : "тыс."}';

bool isLead(dynamic row) {
  if (row is! Map) return false;
  final roles = row['rolesEn'] ?? row['roles'];
  return roles is List ? roles.contains('Main') : row['role'] == 'Main';
}

List<Json> leadCast(List roles) => <String, Json>{
  for (final row in roles.whereType<Json>())
    if (isLead(row) && row['character']?['id'] != null)
      '${row["character"]["id"]}': row,
}.values.toList();

class AnimeView extends StatefulWidget {
  final Json item;
  final Library lib;
  final ValueChanged<Json> open, record;
  final VoidCallback save, love;
  final bool Function() saved, loved;
  final String? hero;
  const AnimeView(
    this.item,
    this.lib,
    this.open,
    this.record,
    this.save,
    this.love,
    this.saved,
    this.loved,
    this.hero, {
    super.key,
  });
  @override
  State<AnimeView> createState() => _AnimeView();
}

class _AnimeView extends State<AnimeView> {
  Json get r => widget.item;
  Library get lib => widget.lib;
  late final data = TitleData(r);
  late Future<Json> stats = data.stats();
  late final Future<String?> id = resolveId();
  Future<String?> resolveId() async => sid(r) ?? (await data.info)['sid'];
  late final cast = characters();
  Future<List<Json>> characters() async {
    final info = await data.info;
    final leads = leadCast(info['characterRoles'] ?? []);
    if (leads.isNotEmpty) return leads;
    final key = await id;
    if (key == null) return [];
    final roles = await getPublic(Uri.parse('$shiki/api/animes/$key/roles'));
    return leadCast([
      for (final row in (roles as List).whereType<Json>())
        if (isLead(row) && row['character'] != null)
          <String, dynamic>{
            ...row,
            'character': {
              ...row['character'] as Json,
              'poster': {
                if (row['character']['image']?['original'] is String)
                  'mainUrl': Uri.parse(shiki)
                      .resolve(row['character']['image']['original']).toString(),
              },
            },
          },
    ]);
  }

  late final similar = findSimilar();
  Future<List<Json>> findSimilar() async {
    final key = await id;
    if (key == null) return [];
    final linked = relations(await data.info).map((v) => v['key']).toSet();
    return parse(
      Source.shiki,
      await getPublic(Uri.parse('$shiki/api/animes/$key/similar')),
    ).where((v) => !linked.contains(v['key'])).take(30).toList();
  }

  List<Json> relations(Json d) {
    final rows = <Json>[];
    for (final rel in d['related'] ?? []) {
      final a = rel['anime'];
      if (a is! Json || !animeRecord(a)) continue;
      final item = parseDiscovery({
        'popular': [a],
      }).first.firstOrNull;
      if (item != null) rows.add({...item, 'relation': rel['relationRu']});
    }
    rows.sort((a, b) => a['year'].toString().compareTo(b['year'].toString()));
    return rows;
  }

  int tab = 0;
  bool expanded = false, changing = false;
  late final reaction = react();
  Json? counts;
  Future<Json> react([bool? desired]) async {
    final title = await id;
    final work = title == null ? r['key'] : 'shiki:$title';
    final Json v = await db.rpc(
      'ani_react',
      params: {'work': work, 'desired': desired},
    );
    if (desired != null)
      storeRow(lib, 'hearts', {...r, 'key': work}, remove: !desired);
    return v;
  }

  Future<void> toggleHeart(bool liked) async {
    if (lib.id == null) {
      feedbackMessage(context, 'Войдите в аккаунт, чтобы поставить лайк');
      return;
    }
    setState(() => changing = true);
    try {
      counts = await react(!liked);
    } catch (_) {
      if (mounted)
        feedbackMessage(context, 'Лайк не сохранён. Попробуйте ещё раз');
    }
    if (mounted) setState(() => changing = false);
  }

  static const tabs = ['Обзор', 'Серии', 'Персонажи', 'Похожие', 'Комментарии'];
  void select(int i) => setState(() => tab = i);
  Future<void> rate() async {
    final n = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 6,
            runSpacing: 8,
            children: [
              for (int i = 1; i <= 10; i++)
                ActionChip(
                  avatar: const Icon(Icons.star_rounded, color: gold),
                  label: Text('$i'),
                  onPressed: () => Navigator.pop(c, i),
                ),
            ],
          ),
        ),
      ),
    );
    if (n == null || !mounted) return;
    lib.number('score${r["key"]}', n);
    storeRow(lib, 'rated', r);
    if (lib.id != null) await rateOnline(context, r['key'], n);
    if (mounted) setState(() => stats = data.stats());
  }

  void share() async {
    final key = await id;
    await Clipboard.setData(
      ClipboardData(
        text: key == null
            ? titleOnly(r)
            : '${titleOnly(r)} https://shikimori.io/animes/$key',
      ),
    );
    if (mounted) feedbackMessage(context, 'Скопировано для отправки');
  }

  void favorite() {
    widget.love();
    setState(() {});
  }

  void bookmark() {
    widget.save();
    setState(() {});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(widget.saved() ? 'В списке' : 'Убрано из списка'),
          action: SnackBarAction(
            label: 'Отменить',
            onPressed: () {
              if (mounted) {
                widget.save();
                setState(() {});
              }
            },
          ),
        ),
      );
  }

  Widget banner() {
    final img = Artwork(r, banner: true);
    return Stack(
      children: [
        SizedBox(
          width: double.infinity,
          height: MediaQuery.sizeOf(context).height.clamp(560, 920) * .37,
          child: widget.hero == null
              ? img
              : Hero(tag: widget.hero!, child: img),
        ),
        const Positioned.fill(
          child: DecoratedBox(decoration: BoxDecoration(gradient: Aurora.mist)),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 10,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(width: 78, height: 117, child: cover(r)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FutureBuilder<Json>(
                      future: data.info,
                      builder: (_, s) => FrostRating(
                        double.tryParse('${s.data?["score"]}') ?? r['score'],
                      ),
                    ),
                    Text(
                      titleOnly(r),
                      style: heading.copyWith(fontSize: 23),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if ((r['alt'] ?? '') != '')
                      Text(
                        r['alt'],
                        style: caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> openPlayer(Release v, List<Release> list, [int? index]) async {
    widget.record(v.item);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Player(
          v.item,
          v.parts,
          initialEpisode: index,
          options: list,
          details: data.info,
        ),
      ),
    );
    if (mounted) setState(() => stats = data.stats());
  }

  Widget rail() => FutureBuilder<List<Release>>(
    future: data.voices,
    builder: (_, snap) {
      final list = snap.data;
      if (list == null) return const SizedBox.shrink();
      if (list.isEmpty)
        return FutureBuilder<Json>(
          future: data.info,
          builder: (_, s) {
            final n = airedCount(r, s.data ?? {});
            if (n < 1) return const SizedBox.shrink();
            return Column(
              children: [
                Row(
                  children: [
                    const Expanded(child: SparkTitle('Серии')),
                    TextButton(
                      onPressed: () => select(1),
                      child: Text('Все серии · $n'),
                    ),
                  ],
                ),
                SizedBox(
                  height: 64,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: n,
                    itemExtent: 120,
                    itemBuilder: (_, i) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: box(Center(child: Text('Серия ${i + 1}')), pad: 6),
                    ),
                  ),
                ),
                const Text(
                  'Данные об эфире · видео недоступно',
                  style: caption,
                ),
              ],
            );
          },
        );
      final pref = lib.p.getString(lib.key('voice'));
      final v =
          list.where((v) => v.item['source'] == pref).firstOrNull ??
          list.where((v) => v.item['key'] == r['key']).firstOrNull ??
          list.first;
      return Column(
        children: [
          Row(
            children: [
              const Expanded(child: SparkTitle('Серии')),
              TextButton(
                onPressed: () => select(1),
                child: Text('Все серии · ${v.parts.length}'),
              ),
            ],
          ),
          FutureBuilder<Json>(
            future: data.info,
            builder: (_, s) => SizedBox(
              height: 122 + MediaQuery.textScalerOf(context).scale(52),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                cacheExtent: 194,
                itemCount: v.parts.length,
                itemExtent: 194,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: EpisodePreview(
                    v.item,
                    v.parts[i],
                    lib.p,
                    lib.id,
                    () => openPlayer(v, list, i),
                    frame: frameFor(list, list.indexOf(v), i),
                    wide: true,
                    minutes: s.data?['duration'] ?? 0,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
  Widget play() => FutureBuilder<List<Release>>(
    future: data.voices,
    builder: (_, snap) {
      if (!snap.hasData) return const LinearProgressIndicator();
      final pref = lib.p.getString(lib.key('voice'));
      final list = snap.requireData;
      final v =
          list.where((v) => v.item['source'] == pref).firstOrNull ??
          list.where((v) => v.item['key'] == r['key']).firstOrNull ??
          list.firstOrNull;
      if (v == null)
        return FilledButton.tonalIcon(
          onPressed: () => select(1),
          icon: const Icon(Icons.list),
          label: const Text('Серии и доступность'),
        );
      final resume =
          lib.p.containsKey(lib.key('last:${v.item["key"]}')) &&
          lib.p.getInt(lib.key('done:${v.item["key"]}')) != 1;
      return GlassAction(
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.play_arrow_rounded),
            Flexible(
              child: Text(
                resume ? 'Продолжить просмотр' : 'Смотреть',
                style: Aurora.button,
              ),
            ),
          ],
        ),
        () => openPlayer(v, list),
        'Смотреть',
        primary: true,
      );
    },
  );
  Widget numbers(Map<String, dynamic> fields) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final e in fields.entries)
        if (e.value is num && e.value >= 0)
          Tooltip(
            message: '${e.key} · ${e.value}',
            child: box(
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (e.key.contains('оцен'))
                    const Icon(Icons.star_rounded, color: gold, size: 16),
                  Text('${e.key} · ${compactNumber(e.value)}', style: caption),
                ],
              ),
              pad: 9,
              radius: 12,
            ),
          ),
    ],
  );
  Widget strip(List<Json> rows) => SizedBox(
    height: 272,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: rows.length,
      separatorBuilder: (_, i) => const SizedBox(width: 12),
      itemBuilder: (_, i) {
        final v = rows[i];
        return SizedBox(
          width: 124,
          child: Column(
            children: [
              Expanded(child: Poster(v, false, () => widget.open(v))),
              if (v['relation'] != null)
                Text(
                  v['relation'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: caption.copyWith(color: ice),
                ),
            ],
          ),
        );
      },
    ),
  );
  Widget linked(Json info) {
    final rows = relations(info);
    return rows.isEmpty
        ? const SizedBox.shrink()
        : Column(
            children: [
              const SparkTitle('Связанные аниме'),
              const Text('В порядке выхода', style: caption),
              strip(rows),
            ],
          );
  }

  Widget overview() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      banner(),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [
                r['year'],
                r['format'],
                r['statusLabel'],
                if (r['episodeCount'] != null) '${r["episodeCount"]} сер.',
              ].whereType<String>().where((s) => s.isNotEmpty).join('  ·  '),
              style: caption,
            ),
            const SizedBox(height: 12),
            play(),
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              children: [
                IconButton(
                  tooltip: 'В список',
                  onPressed: bookmark,
                  icon: Icon(
                    widget.saved()
                        ? Icons.bookmark
                        : Icons.bookmark_add_outlined,
                  ),
                ),
                IconButton(
                  tooltip: 'Категория',
                  onPressed: () => pickList(context, lib, r),
                  icon: const Icon(Icons.playlist_add),
                ),
                TextButton.icon(
                  onPressed: rate,
                  icon: const Icon(Icons.star_rounded, color: gold),
                  label: Text(
                    '${lib.p.getInt(lib.key("score${r['key']}")) ?? "Оценить"}',
                  ),
                ),
                FutureBuilder<Json>(
                  future: reaction,
                  builder: (_, s) {
                    final state = counts ?? s.data;
                    if (state == null) return const SizedBox.shrink();
                    final liked = state['liked'] == true;
                    return TextButton.icon(
                      onPressed: changing ? null : () => toggleHeart(liked),
                      icon: Icon(
                        liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                      ),
                      label: Text('${state["likes"]}'),
                    );
                  },
                ),
              ],
            ),
            rail(),
            people(true),
            FutureBuilder<Json>(
              future: stats,
              builder: (_, s) {
                if (s.hasError) {
                  return TextButton.icon(
                    onPressed: () => setState(() => stats = data.stats()),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Загрузить статистику AniLux'),
                  );
                }
                if (!s.hasData) return const SizedBox.shrink();
                final d = s.requireData;
                return Column(
                  children: [
                    const SparkTitle('Зрители AniLux'),
                    FutureBuilder<Json>(
                      future: reaction,
                      builder: (_, snapshot) => numbers({
                        'Нравится': (counts ?? snapshot.data)?['likes'],
                        'Смотрели от 30 с': d['viewers'],
                        'В избранном': d['favorites'],
                        'Число оценок': d['ratings'],
                        'Средняя оценка': d['average'],
                      }),
                    ),
                  ],
                );
              },
            ),
            FutureBuilder<Json>(
              future: data.info,
              builder: (_, s) {
                final d = s.data ?? {};
                final desc = russian(d['info']) ?? russian(r['info']);
                final genres = [
                  for (final g in d['genres'] ?? [])
                    if (g['russian'] != null) g['russian'],
                ];
                final votes = (d['scoresStats'] as List? ?? []).fold<int>(
                  0,
                  (n, v) => n + (v['count'] as int),
                );
                final status = {
                  for (final v in d['statusesStats'] ?? [])
                    v['status']: v['count'],
                };
                final trailer = (d['videos'] as List? ?? [])
                    .where((v) => v['kind'] == 'pv')
                    .map((v) => Uri.tryParse(v['url'] ?? ''))
                    .whereType<Uri>()
                    .where(
                      (u) =>
                          u.scheme == 'https' &&
                          [
                            'youtube.com',
                            'www.youtube.com',
                            'youtu.be',
                            'vk.com',
                          ].contains(u.host),
                    )
                    .firstOrNull;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final g in [
                          if ((d['duration'] ?? 0) > 0) '${d["duration"]} мин',
                          if (d['rating'] != null)
                            d['rating'].toString().toUpperCase().replaceAll(
                              '_',
                              '-',
                            ),
                          ...genres.isEmpty ? r['genres'] ?? [] : genres,
                        ])
                          box(Text('$g', style: caption), pad: 7, radius: 10),
                      ],
                    ),
                    if (s.connectionState != ConnectionState.done)
                      const LinearProgressIndicator(),
                    if (desc != null) ...[
                      const SizedBox(height: 18),
                      const SparkTitle('Описание'),
                      const SizedBox(height: 8),
                      Text(
                        desc,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.55,
                          color: Aurora.ink,
                        ),
                        maxLines: expanded ? null : 3,
                        overflow: expanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                      ),
                      if (desc.length > 60 || desc.contains('\n'))
                        TextButton(
                          onPressed: () => setState(() => expanded = !expanded),
                          child: Text(
                            expanded ? 'Свернуть' : 'Читать полностью',
                          ),
                        ),
                    ],
                    if (trailer != null)
                      TextButton.icon(
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Трейлер'),
                        onPressed: () async {
                          try {
                            if (await launchUrl(
                              trailer,
                              mode: LaunchMode.externalApplication,
                            ))
                              return;
                          } catch (_) {}
                          if (mounted)
                            feedbackMessage(
                              context,
                              'Не удалось открыть трейлер',
                            );
                        },
                      ),
                    if (status.isNotEmpty || votes > 0) ...[
                      const SizedBox(height: 14),
                      Audience(status, d['scoresStats'] ?? []),
                    ],
                    if ((d['screenshots'] ?? []).isNotEmpty)
                      Gallery(d['screenshots']),
                    if ((d['companies'] ?? []).isNotEmpty ||
                        (d['people'] ?? []).isNotEmpty) ...[
                      const SizedBox(height: 18),
                      const SparkTitle('Создатели'),
                      for (final company in d['companies'] ?? [])
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.business_outlined),
                            title: Text(company['name']),
                            subtitle: const Text('Студия'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => studio(company),
                          ),
                        ),
                      for (final line in d['people'] ?? [])
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.person_outline),
                            title: Text(line),
                          ),
                        ),
                    ],
                    const SizedBox(height: 12),
                    linked(d),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    ],
  );
  Future<void> studio(Json company) async {
    final future = getPublic(
      Uri.parse(
        '$shiki/api/animes?studio=${company["id"]}&limit=40&censored=true',
      ),
    ).then((v) => parse(Source.shiki, v));
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(company['name'])),
          body: SafeArea(
            child: FutureBuilder<List<Json>>(
              future: future,
              builder: (_, s) => s.hasError
                  ? const Center(child: Text('Студия недоступна'))
                  : !s.hasData
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: s.requireData.length,
                      itemBuilder: (_, i) => animeTile(
                        s.requireData[i],
                        () => widget.open(s.requireData[i]),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget portrait(Json row) {
    final c = row['character'];
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CharacterPage(row, lib, widget.open)),
      ),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox.expand(
                child: cover({'photo': c['poster']?['mainUrl']}),
              ),
            ),
          ),
          Text(
            (c['russian'] ?? '') == '' ? c['name'] : c['russian'],
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (c['russian'] != null)
            Text(
              c['name'],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: caption,
            ),
        ],
      ),
    );
  }

  Widget people(bool preview) => FutureBuilder<List<Json>>(
    future: cast,
    builder: (_, s) {
      if (!s.hasData)
        return preview
            ? const SizedBox.shrink()
            : s.hasError
            ? const Text('Не удалось получить персонажей')
            : const LinearProgressIndicator();
      final rows = s.requireData;
      if (rows.isEmpty)
        return preview
            ? const SizedBox.shrink()
            : const Text('Главные герои сезона пока не указаны');
      if (preview)
        return Column(
          children: [
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: SparkTitle('Главные герои')),
                TextButton(
                  onPressed: () => select(2),
                  child: Text('Все · ${rows.length}'),
                ),
              ],
            ),
            SizedBox(
              height: 168,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: rows.length,
                itemExtent: 96,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: SizedBox(width: 86, child: portrait(rows[i])),
                ),
              ),
            ),
          ],
        );
      return Column(
        children: [
          const SparkTitle('Главные герои'),
          Wrap(
            spacing: 10,
            runSpacing: 14,
            children: [
              for (final row in rows)
                SizedBox(width: 104, height: 201, child: portrait(row)),
            ],
          ),
        ],
      );
    },
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        titleOnly(r),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      actions: [
        IconButton(
          tooltip: 'Скопировать ссылку',
          onPressed: share,
          icon: const Icon(Icons.ios_share),
        ),
        IconButton(
          tooltip: 'Избранное',
          onPressed: favorite,
          icon: Icon(
            widget.loved() ? Icons.favorite : Icons.favorite_outline,
            color: widget.loved() ? coral : ice,
          ),
        ),
      ],
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                for (final (i, name) in tabs.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ChoiceChip(
                      selected: tab == i,
                      label: Text(name),
                      onSelected: (_) => select(i),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: ListView(
                key: PageStorageKey('work/${r["key"]}/$tab'),
                padding: tab == 0 ? EdgeInsets.zero : const EdgeInsets.all(14),
                children: [
                  switch (tab) {
                    0 => overview(),
                    1 => Column(
                      children: [
                        TitlePanel(
                          data,
                          onPlay: widget.record,
                          lib: lib,
                          episodesOnly: true,
                        ),
                        FutureBuilder<Json>(
                          future: data.info,
                          builder: (_, s) => linked(s.data ?? {}),
                        ),
                      ],
                    ),
                    2 => people(false),
                    3 => Column(
                      children: [
                        FutureBuilder<Json>(
                          future: data.info,
                          builder: (_, s) => linked(s.data ?? {}),
                        ),
                        const SparkTitle('Похожие аниме'),
                        FutureBuilder<List<Json>>(
                          future: similar,
                          builder: (_, s) => s.hasError
                              ? const Text('Подборка недоступна')
                              : !s.hasData
                              ? const LinearProgressIndicator()
                              : s.requireData.isEmpty
                              ? const Text('Нет рекомендаций')
                              : strip(s.requireData),
                        ),
                      ],
                    ),
                    _ => Comments(r),
                  },
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class CharacterPage extends StatefulWidget {
  final Json row;
  final Library lib;
  final ValueChanged<Json> open;
  const CharacterPage(this.row, this.lib, this.open, {super.key});
  @override
  State<CharacterPage> createState() => _CharacterPage();
}

class _CharacterPage extends State<CharacterPage> {
  late final Json c = widget.row['character'];
  late final info = getPublic(Uri.parse('$shiki/api/characters/${c["id"]}'));
  bool reveal = false;
  @override
  Widget build(BuildContext context) {
    final key = 'character:${c["id"]}';
    final liked = widget.lib.rows('characters').any((r) => r['key'] == key);
    return Scaffold(
      appBar: AppBar(
        title: Text(c['russian'] ?? c['name']),
        actions: [
          IconButton(
            tooltip: liked ? 'Убрать из любимых' : 'В любимые',
            onPressed: () => setState(
              () => storeRow(widget.lib, 'characters', {
                'key': key,
                'role': widget.row,
              }, remove: liked),
            ),
            icon: Icon(
              liked ? Icons.favorite : Icons.favorite_border,
              color: ice,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: SizedBox(
                width: 180,
                height: 250,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: cover({'photo': c['poster']?['mainUrl']}),
                ),
              ),
            ),
            Text(c['name'], style: heading, textAlign: TextAlign.center),
            const Text(
              'Главная роль',
              textAlign: TextAlign.center,
              style: caption,
            ),
            FutureBuilder<dynamic>(
              future: info,
              builder: (_, s) {
                if (s.hasError) return const Text('Биография недоступна');
                if (!s.hasData) return const LinearProgressIndicator();
                final d = s.requireData;
                final bio = russian(d['description']);
                final appearances = parse(
                  Source.shiki,
                  (d['animes'] as List? ?? []).where(isLead).toList(),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (bio != null && bio.isNotEmpty) ...[
                      TextButton.icon(
                        onPressed: () => setState(() => reveal = !reveal),
                        icon: Icon(
                          reveal ? Icons.visibility_off : Icons.visibility,
                        ),
                        label: Text(
                          reveal
                              ? 'Скрыть биографию'
                              : 'Биография · возможны спойлеры',
                        ),
                      ),
                      if (reveal)
                        Text(bio, style: const TextStyle(height: 1.55)),
                    ],
                    if ((d['seyu'] ?? []).isNotEmpty) ...[
                      const SparkTitle('Актёры озвучивания'),
                      for (final person in d['seyu'])
                        ListTile(
                          title: Text(person['russian'] ?? person['name']),
                          subtitle: Text(person['name']),
                        ),
                    ],
                    if (appearances.isNotEmpty) ...[
                      const SparkTitle('Аниме с главной ролью'),
                      for (final r in appearances)
                        animeTile(r, () => widget.open(r)),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
