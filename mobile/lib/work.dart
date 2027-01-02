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
part 'cinema.dart';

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
  final TitleData? source;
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
    this.source,
    super.key,
  });
  @override
  State<AnimeView> createState() => _AnimeView();
}

class _AnimeView extends State<AnimeView> {
  Json get r => widget.item;
  Library get lib => widget.lib;
  late final data = widget.source ?? TitleData(r);
  late Future<Json> stats = data.stats();
  late final Future<String?> id = resolveId();
  Future<String?> resolveId() async => sid(r) ?? (await data.info)['sid'];
  late final cast = characters();
  Future<List<Json>> characters() async {
    final info = await data.info;
    final leads = titleCast(info['characterRoles'] ?? []);
    if (leads.isNotEmpty) return leads;
    final key = await id;
    if (key == null) return [];
    final roles = await getPublic(Uri.parse('$shiki/api/animes/$key/roles'));
    return titleCast([
      for (final row in (roles as List).whereType<Json>())
        if (row['character'] != null)
          <String, dynamic>{
            ...row,
            'character': {
              ...row['character'] as Json,
              'poster': {
                if (row['character']['image']?['original'] is String)
                  'mainUrl': Uri.parse(
                    shiki,
                  ).resolve(row['character']['image']['original']).toString(),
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
      if (item != null)
        rows.add({
          ...item,
          'small': a['poster']?['mainUrl'],
          'date': airDate(a),
          'relation': rel['relationRu'],
        });
    }
    rows.sort((a, b) => a['year'].toString().compareTo(b['year'].toString()));
    return rows;
  }

  Widget marathon(Json d) => FutureBuilder<List<Release>>(
    future: data.voices,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done)
        return const SizedBox.shrink();
      final versions = snapshot.data ?? const <Release>[];
      final keys = {
        r['key'],
        if (d['sid'] != null) 'shiki:${d["sid"]}',
        for (final v in versions) v.item['key'],
      };
      int read(String k) => lib.p.getInt(lib.key(k)) ?? 0;
      final seen = <int>{};
      for (final v in versions) {
        for (final (i, part) in v.parts.indexed) {
          if (read('watched:${v.item["key"]}:${part.name}') == 1)
            seen.add(int.tryParse(episodeNumber(part) ?? '') ?? i + 1);
        }
      }
      int watched = seen.length;
      for (final item in [r, ...lib.rows('shelves')]) {
        if (!keys.contains(item['key'])) continue;
        final manual = int.tryParse('${item["manualWatched"]}') ?? 0;
        if (manual > watched) watched = manual;
      }
      for (final k in keys) {
        final count = read('done:$k') == 1
            ? read('count:$k')
            : seen.isEmpty
            ? read('last:$k')
            : 0;
        if (count > watched) watched = count;
      }
      final plan = marathonPlan(r, d, watched, pace, DateTime.now());
      if (plan == null) return const SizedBox.shrink();
      final date = plan.end;
      String two(int n) => n.toString().padLeft(2, '0');
      return Container(
        margin: const EdgeInsets.only(top: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: accentInk.withValues(alpha: .34)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accentInk.withValues(alpha: .18),
              purple.withValues(alpha: .06),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.ac_unit, color: accentInk),
                const SizedBox(width: 8),
                const Expanded(child: Text('Марафон', style: heading)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${plan.minutes ~/ 60} ч ${two(plan.minutes % 60)} мин',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              'Осталось серий · ${plan.left}${plan.ongoing ? " · Только вышедшие" : ""}',
              style: secondaryLabel,
            ),
            const SizedBox(height: 16),
            const Text('Серий в день'),
            Wrap(
              spacing: 8,
              children: [
                for (final n in [1, 3, 5])
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text('  $n  '),
                    selected: n == pace,
                    onSelected: (_) => setState(() => pace = n),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Если начать сегодня, финиш — ${two(date.day)}.${two(date.month)}.${date.year}',
              style: TextStyle(color: accentInk, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    },
  );
  int tab = 0;
  int pace = 3;
  bool expanded = false, changing = false;
  late final reaction = react();
  Json? counts;
  Future<Json> react([bool? desired]) async {
    final title = await id;
    final work = title == null ? r['key'] : 'shiki:$title';
    final v = await data.react(work, desired);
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
  int? get score => lib.p.getInt(lib.key('score${r["key"]}'));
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
                  backgroundColor: score == i ? const Color(0xff30548a) : null,
                  avatar: const Icon(Icons.star_rounded, color: gold),
                  label: Text('$i'),
                  onPressed: () => Navigator.pop(c, i),
                ),
              if (score != null)
                TextButton.icon(
                  onPressed: () => Navigator.pop(c, 0),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Удалить оценку'),
                ),
            ],
          ),
        ),
      ),
    );
    if (n == null || !mounted) return;
    if (n == 0) {
      final key = 'score${r["key"]}';
      final library = lib;
      if (library.id != null) {
        try {
          await db.rpc('ani_unrate', params: {'work': r['key']});
        } catch (_) {
          if (!mounted) return;
          final local = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('Сервер не подтвердил удаление'),
              content: const Text(
                'Убрать оценку из личной библиотеки? В общем рейтинге она может остаться.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: const Text('Отмена'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Убрать из библиотеки'),
                ),
              ],
            ),
          );
          if (local != true) return;
        }
      }
      if (!mounted) return;
      storeRow(library, 'rated', r, remove: true);
      await library.p.remove(library.key(key));
      library.dirty(key);
      if (mounted) reloadStats();
      return;
    }
    lib.number('score${r["key"]}', n);
    storeRow(lib, 'rated', r);
    if (lib.id != null) await rateOnline(context, r['key'], n);
    if (mounted) reloadStats();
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
    if (mounted) reloadStats();
  }

  Widget numbers(Map<String, dynamic> fields) => LayoutBuilder(
    builder: (context, bounds) {
      const icons = {
        'Запланировано': Icons.bookmark_add_outlined,
        'Смотрю': Icons.play_circle_outline,
        'Просмотрено': Icons.task_alt,
        'Брошено': Icons.cancel_outlined,
        'Отложено': Icons.pause_circle_outline,
        'Смотрели от 30 с': Icons.visibility_outlined,
        'В избранном': Icons.favorite_border,
        'Лайки': Icons.thumb_up_outlined,
      };
      final columns = bounds.maxWidth > 490 ? 3 : 2;
      final light = Theme.of(context).brightness == Brightness.light;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in fields.entries)
            if (e.value is num && e.value >= 0)
              Container(
                width: (bounds.maxWidth - (columns - 1) * 8) / columns,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(17),
                  gradient: LinearGradient(
                    colors: light
                        ? const [Colors.white, Color(0xffdcf0ff)]
                        : const [Color(0xff193756), Color(0xff101f35)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          icons[e.key],
                          size: 20,
                          color: light ? Colors.blue.shade800 : ice,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text('${e.value}', style: heading),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      e.key,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      );
    },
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
              Expanded(
                child: Poster({...v, 'score': 0}, false, () => widget.open(v)),
              ),
              if (v['relation'] != null)
                Text(
                  v['relation'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: secondaryLabel.copyWith(color: accentInk),
                ),
            ],
          ),
        );
      },
    ),
  );
  Widget linked(Json info) => seasons(info);
  void refreshPage() => setState(() {});
  void expandDescription() => setState(() => expanded = !expanded);
  void reloadStats() {
    final next = data.stats();
    setState(() {
      stats = next;
    });
  }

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
                      itemBuilder: (_, i) => animeTile({
                        ...s.requireData[i],
                        'score': 0,
                      }, () => widget.open(s.requireData[i])),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tab == 0 ? 'AniLux' : tabs[tab], style: heading),
      actions: [
        IconButton(
          tooltip: 'Скопировать ссылку',
          onPressed: share,
          icon: const Icon(Icons.ios_share),
        ),
        PopupMenuButton<int>(
          tooltip: 'Разделы',
          onSelected: select,
          itemBuilder: (_) => [
            for (final e in tabs.indexed)
              CheckedPopupMenuItem(
                value: e.$1,
                checked: tab == e.$1,
                child: Text(e.$2),
              ),
          ],
        ),
      ],
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          if (tab != 0)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => select(0),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('К обзору'),
              ),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: tab == 2
                  ? castList()
                  : ListView(
                      key: PageStorageKey('work/${r["key"]}/$tab'),
                      padding: tab == 0
                          ? EdgeInsets.zero
                          : const EdgeInsets.all(14),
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

                          3 => Column(
                            children: [
                              FutureBuilder<Json>(
                                future: data.info,
                                builder: (_, s) => linked(s.data ?? {}),
                              ),
                              const Text('Похожие аниме', style: heading),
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
            Text(
              isLead(widget.row) ? 'Главная роль' : 'Персонаж второго плана',
              textAlign: TextAlign.center,
              style: secondaryLabel,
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
                      const Text('Актёры озвучивания', style: heading),
                      for (final person in d['seyu'])
                        ListTile(
                          title: Text(person['russian'] ?? person['name']),
                          subtitle: Text(person['name']),
                        ),
                    ],
                    if (appearances.isNotEmpty) ...[
                      const Text('Аниме с главной ролью', style: heading),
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

({int minutes, int left, DateTime end, bool ongoing})? marathonPlan(
  Json item,
  Json info,
  int watched,
  int pace,
  DateTime today,
) {
  final ongoing = info['status'] != null
      ? info['status'] == 'ongoing'
      : item['ongoing'] == true || item['statusLabel'] == 'Онгоинг';
  if (info['status'] == 'anons' || item['statusLabel'] == 'Не вышел')
    return null;
  final raw = ongoing
      ? info['episodesAired'] ?? item['aired']
      : info['episodes'] ?? item['episodeCount'];
  final count = int.tryParse('$raw');
  final duration = int.tryParse('${info["duration"] ?? item["duration"]}');
  if (count == null ||
      duration == null ||
      count <= watched ||
      duration <= 0 ||
      pace <= 0)
    return null;
  final left = count - watched;
  return (
    minutes: left * duration,
    left: left,
    end: DateTime(
      today.year,
      today.month,
      today.day + (left / pace).ceil() - 1,
    ),
    ongoing: ongoing,
  );
}
