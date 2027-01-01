import 'dart:async';
import 'manga.dart';
import 'explore.dart';
import 'title_page.dart';
import 'artwork.dart';
import 'leaderboard.dart';
import 'winter.dart';
import 'discovery.dart';
import 'mascot.dart';
import 'library.dart';
import 'talk.dart';
import 'hub.dart';
import 'member.dart';
import 'account.dart';
import 'dart:math';
import 'package:flutter/services.dart';
import 'community.dart';
import 'design.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'player.dart';
import 'catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await connectAccount();
  listenAccount();
  final prefs = await SharedPreferences.getInstance();
  frostMotion.value = prefs.getBool('winterMotion') ?? true;
  final visits = prefs.getStringList('visits') ?? [];
  if (!visits.contains(today())) {
    await prefs.setStringList('visits', [...visits, today()]);
    await prefs.setInt('coins', (prefs.getInt('coins') ?? 0) + 10);
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    showRecovery();
  });
  runApp(
    MaterialApp(
      navigatorKey: appNavigation,
      builder: (context, child) => ValueListenableBuilder<bool>(
        valueListenable: frostMotion,
        child: child,
        builder: (context, enabled, content) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations:
                !enabled || MediaQuery.disableAnimationsOf(context),
          ),
          child: SnowTaps(content!),
        ),
      ),
      debugShowCheckedModeBanner: false,
      title: 'AniLux',
      theme: theme,
      home: ValueListenableBuilder(
        valueListenable: member,
        builder: (context, m, _) {
          if (m.isEmpty && db.auth.currentUser != null)
            return const Scaffold(body: Center(child: LuxPet(walking: true)));
          if (m['error'] == true)
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Профиль недоступен'),
                    TextButton(
                      onPressed: () => visit(),
                      child: const Text('Повторить'),
                    ),
                    TextButton(
                      onPressed: () => db.auth.signOut(),
                      child: const Text('Выйти'),
                    ),
                  ],
                ),
              ),
            );
          if (m['id'] != null && m['nick'] == null)
            return Editor(m, first: true);
          return Home(prefs, key: ValueKey(m['id']));
        },
      ),
    ),
  );
}

class Home extends StatefulWidget {
  final SharedPreferences prefs;
  const Home(this.prefs, {super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  late final cloud = libraryFor(widget.prefs, member.value['id']);
  late final lifecycle = AppLifecycleListener(onResume: refreshCloud);
  List<Json> alerts = [];
  int buildNumber = 0;
  void refreshCloud() {
    cloud.sync(pull: true);
    checkAlerts();
  }

  void restored() {
    if (!mounted) return;
    setState(() {
      favorites
        ..clear()
        ..addAll(cloud.rows('favorites'));
      saved
        ..clear()
        ..addAll(cloud.rows('saved'));
      history
        ..clear()
        ..addAll(cloud.rows('history'));
    });
  }

  @override
  void initState() {
    super.initState();
    lifecycle;
    cloud.changes.addListener(restored);
    cloud.sync(pull: true).then((_) => checkAlerts());
    latestBuild()
        .then((n) {
          if (mounted) setState(() => buildNumber = n);
        })
        .catchError((_) {});
  }

  bool checking = false;
  Future<void> checkAlerts() async {
    if (!mounted || checking) return;
    checking = true;
    final news = <Json>[];
    if ((widget.prefs.getInt(cloud.key('notify')) ?? 1) == 0) {
      setState(() {
        checking = false;
        alerts = [];
      });
      return;
    }
    final subs = cloud.rows('subscriptions');
    if (subs.isNotEmpty)
      try {
        final now = await mangaList(
          ids: subs
              .take(24)
              .map((e) => e['key'].toString().substring(3))
              .toList(),
        );
        for (final r in now) {
          if (r['latest'] != null &&
              subs.any(
                (v) => v['key'] == r['key'] && v['latest'] != r['latest'],
              ))
            news.add(r);
        }
      } catch (_) {}

    for (final item in saved.where(playable).take(12).toList()) {
      if (!mounted) break;
      try {
        final count = (await episodes(
          item,
        ).timeout(const Duration(seconds: 8))).length;
        final k = cloud.key('known.${item["key"]}');
        final previous = widget.prefs.getInt(k);
        if (count > 0 && previous == null) widget.prefs.setInt(k, count);
        if (previous != null && count > previous)
          news.add({...item, 'newCount': count});
      } catch (_) {}
    }
    if (mounted)
      setState(() {
        checking = false;
        alerts = news;
      });
  }

  void inbox() => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(18),
        children: [
          const Text('Уведомления', style: heading),
          SwitchListTile(
            title: const Text('Проверять выпуски при входе'),
            value: (widget.prefs.getInt(cloud.key('notify')) ?? 1) == 1,
            onChanged: (v) {
              cloud.number('notify', v ? 1 : 0);
              Navigator.pop(ctx);
              checkAlerts();
            },
          ),
          for (final r in alerts)
            if (r['latest'] != null)
              ListTile(
                title: Text(r['title']),
                subtitle: const Text('Новая глава'),
                onTap: () {
                  storeRow(cloud, 'subscriptions', r);
                  setState(() => alerts.remove(r));
                  Navigator.pop(ctx);
                  openBook(context, cloud, r);
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.play_circle_outline),
                title: Text(r['title']),
                subtitle: Text('Доступно серий  ${r["newCount"]}'),
                onTap: () {
                  widget.prefs.setInt(
                    cloud.key('known.${r["key"]}'),
                    r['newCount'],
                  );
                  setState(() => alerts.remove(r));
                  Navigator.pop(ctx);
                  detail(r);
                },
              ),
          if (alerts.isEmpty)
            Text(
              checking ? 'Проверяем серии…' : 'Новых серий пока нет',
              style: caption,
            ),
          const Text(
            'При входе проверяем до 12 аниме и до 24 подписок на мангу.',
            style: caption,
          ),
          ListTile(
            leading: const Icon(Icons.system_update),
            title: Text(
              buildNumber > 16
                  ? 'В репозитории новая версия'
                  : 'AniLux Aurora · 3.3.0 · Сборки GitHub',
            ),
            onTap: openUpdates,
          ),
          ValueListenableBuilder(
            valueListenable: cloud.status,
            builder: (_, v, child) => ListTile(
              title: Text(v),
              leading: const Icon(Icons.cloud_sync),
              onTap: () {
                refreshCloud();
                Navigator.pop(ctx);
              },
            ),
          ),
          if (cloud.id != null)
            TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: ctx,
                  builder: (d) => AlertDialog(
                    title: const Text('Перенести данные гостя?'),
                    content: const Text(
                      'Общий список, история, оценки и позиции просмотра с этого телефона будут скопированы в текущий аккаунт. Существующие записи сохранятся.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(d, false),
                        child: const Text('Отмена'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(d, true),
                        child: const Text('Импортировать'),
                      ),
                    ],
                  ),
                );
                if (ok == true && ctx.mounted) {
                  cloud.importGuest();
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Импорт данных гостя'),
            ),
        ],
      ),
    ),
  );
  late Future<List<Json>> schedule = calendar()..ignore();
  late Future<List<Json>> books = mangaList()..ignore();
  int cycle = 0;
  String? year;
  int? minimum;
  bool released = false;
  Timer? debounce;
  void searchNow() {
    debounce?.cancel();
    final q = search.text.trim();
    if (q.isNotEmpty)
      cloud.list('searches', [
        {'key': q},
        ...cloud.rows('searches').where((r) => r['key'] != q).take(14),
      ]);
    reload(1);
  }

  void filters() => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: StatefulBuilder(
        builder: (_, refresh) => SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Параметры поиска', style: heading),
                DropdownButton<String>(
                  isExpanded: true,
                  value: year ?? '',
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Любой год')),
                    for (int i = DateTime.now().year + 2; i >= 1960; i--)
                      DropdownMenuItem(value: '$i', child: Text('$i')),
                  ],
                  onChanged: (v) => refresh(() => year = v == '' ? null : v),
                ),
                DropdownButton<int>(
                  isExpanded: true,
                  value: minimum ?? 0,
                  items: [
                    for (int i = 0; i < 10; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(i == 0 ? 'Любая оценка' : 'От $i баллов'),
                      ),
                  ],
                  onChanged: (v) => refresh(() => minimum = v == 0 ? null : v),
                ),
                CheckboxListTile(
                  title: const Text('Только завершённые'),
                  value: released,
                  onChanged: (v) => refresh(() => released = v!),
                ),
                FilledButton(
                  onPressed: () {
                    if (released) ongoing = soon = false;
                    Navigator.pop(ctx);
                    searchNow();
                  },
                  child: const Text('Применить'),
                ),
                for (final r in cloud.rows('searches').take(6))
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: Text(r['key']),
                    onTap: () {
                      search.text = r['key'];
                      Navigator.pop(ctx);
                      searchNow();
                    },
                  ),
                TextButton(
                  onPressed: () {
                    cloud.list('searches', []);
                    refresh(() {});
                  },
                  child: const Text('Очистить историю'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  void chooseGenres() {
    final selected = cloud.rows('genres').map((e) => e['key']).toSet();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (_, refresh) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Любимые жанры', style: heading),
            Wrap(
              spacing: 6,
              children: [
                for (final g in genreIds.keys)
                  FilterChip(
                    label: Text(g),
                    selected: selected.contains(g),
                    onSelected: (v) => refresh(() {
                      if (v) {
                        selected.add(g);
                      } else {
                        selected.remove(g);
                      }
                    }),
                  ),
              ],
            ),
            FilledButton(
              onPressed: () {
                cloud.list('genres', [
                  for (final g in selected)
                    {
                      'key': g,
                      'genres': [g],
                    },
                ]);
                Navigator.pop(ctx);
                setState(() {});
              },
              child: const Text('Сохранить'),
            ),
            if (cloud.rows('ignored').isNotEmpty)
              TextButton(
                onPressed: () {
                  cloud.list('ignored', []);
                  Navigator.pop(ctx);
                  setState(() {});
                },
                child: const Text('Вернуть скрытые рекомендации'),
              ),
          ],
        ),
      ),
    );
  }

  Widget personalized(List<Json> rows) => Column(
    children: [
      ListTile(
        title: const Text('Персонально для тебя', style: heading),
        subtitle: Text(
          cloud.rows('genres').isEmpty
              ? 'Выбрать любимые жанры'
              : 'Изменить интересы',
        ),
        onTap: chooseGenres,
        trailing: IconButton(
          onPressed: () => setState(() => cycle++),
          icon: const Icon(Icons.refresh),
        ),
      ),
      if (rows.isNotEmpty)
        SizedBox(
          height: 207,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: rows.length,
            separatorBuilder: (_, i) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final r = rows[i];
              return SizedBox(
                width: 258,
                child: InkWell(
                  onTap: () => detail(r),
                  child: Column(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              cover(r),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: Aurora.mist,
                                ),
                              ),
                              Positioned(
                                bottom: 10,
                                left: 12,
                                right: 12,
                                child: Text(
                                  r['title'],
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(
                          Icons.visibility_off_outlined,
                          size: 15,
                        ),
                        label: const Text('Не интересно'),
                        onPressed: () =>
                            setState(() => storeRow(cloud, 'ignored', r)),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
    ],
  );
  final search = TextEditingController();
  Source source = Source.shiki;
  String query = '';
  int page = 1, tab = 0;
  late final saved = (widget.prefs.getStringList(cloud.key('saved')) ?? [])
      .map((v) => jsonDecode(v) as Json)
      .toList();
  late Future<List<Json>> result = load()..ignore();
  Future<List<Json>> load() => fetch(
    source,
    query,
    page,
    genre: genre,
    season: year,
    minScore: minimum,
    order: sort,
    status: released
        ? "released"
        : soon
        ? 'anons'
        : ongoing
        ? 'ongoing'
        : null,
    movies: films,
    rated: high,
  ).timeout(const Duration(seconds: 20));
  void reload(int n) => setState(() {
    page = n;
    query = search.text.trim();
    if (query.isNotEmpty) quest("search");
    result = load()..ignore();
  });
  @override
  void dispose() {
    libraryUpdates.dispose();
    lifecycle.dispose();
    cloud.changes.removeListener(restored);
    carousel.dispose();
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  late final favorites = cloud.rows('favorites');
  bool loved(Json item) => favorites.any((v) => v['key'] == item['key']);
  void love(Json item) {
    setState(() {
      if (loved(item)) {
        favorites.removeWhere((v) => v['key'] == item['key']);
      } else {
        favorites.insert(0, item);
      }
    });
    cloud.list('favorites', favorites);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1300),
          content: Text(
            loved(item) ? 'Добавлено в избранное' : 'Убрано из избранного',
          ),
        ),
      );
  }

  int libraryTab = 0;
  bool has(Json item) => saved.any((v) => v['key'] == item['key']);
  late final history = (widget.prefs.getStringList(cloud.key('history')) ?? [])
      .map((s) => jsonDecode(s) as Json)
      .toList();
  Future<List<Json>> recentTitles() async {
    try {
      final data = await premieres().timeout(const Duration(seconds: 10));
      if (data.isNotEmpty) return data;
    } catch (_) {}
    try {
      return await fetch(
        Source.shiki,
        '',
        1,
        order: 'aired_on',
        season: seasonOf(DateTime.now()),
        status: 'ongoing,released',
      ).timeout(const Duration(seconds: 12));
    } catch (_) {
      return [];
    }
  }

  late Future<List<Json>> recent = recentTitles();
  int rankKey = 0;
  late Future<List<List<Json>>> feed = loadFeed();
  Future<List<List<Json>>> loadFeed() async {
    final items = await Future.wait([
      for (final s in [Source.libria, Source.vost])
        fetch(
          s,
          '',
          1,
        ).timeout(const Duration(seconds: 20)).catchError((_) => <Json>[]),
    ]);
    if (mounted) warmArtwork(context, mixReleases(items).take(2).toList());
    return items;
  }

  void remember(Json item) {
    setState(() {
      history.removeWhere((row) => row['key'] == item['key']);
      history.insert(0, item);
      if (history.length > 80) history.removeLast();
    });
    cloud.list('history', history);
  }

  bool pass = false, ongoing = false;
  void quest(String key) {
    final p = widget.prefs;
    if (p.getString(key) == today()) return;
    p.setString(key, today());
    p.setInt('xp', (p.getInt('xp') ?? 0) + 10);
  }

  bool launching = false;
  Future<void> watch(Json item) async {
    if (launching) return;
    setState(() => launching = true);
    final match = await resolveRelease(item);
    if (!mounted) return;
    setState(() => launching = false);
    if (ModalRoute.of(context)?.isCurrent != true || tab != 0) return;
    if (match == null) {
      detail(item);
      feedbackMessage(context, 'Серии недоступны. Попробуйте позже.');
      return;
    }
    remember(match.item);
    quest('play');
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => Player(match.item, match.parts)),
    );
  }

  Future<List<Json>> rankedPlays(bool lifetime) async {
    try {
      final List keys = await db
          .rpc('ani_charts', params: {'lifetime': lifetime})
          .timeout(const Duration(seconds: 8));
      final rows = await Future.wait(
        keys.map(
          (r) => byReleaseKey(
            r['release_key'],
          ).timeout(const Duration(seconds: 9), onTimeout: () => null),
        ),
      );
      return rows.whereType<Json>().toList();
    } catch (_) {
      return [];
    }
  }

  late var month = rankedPlays(false), allTime = rankedPlays(true);
  void detail(Json item, {String? heroTag}) {
    final details = TitleData(item);
    final p = widget.prefs;
    final key = item['key'];
    void rate(BuildContext ctx, StateSetter refresh) => showDialog(
      context: ctx,
      builder: (c) => SimpleDialog(
        title: const Text('Оценить'),
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (int i = 1; i <= 10; i++)
                TextButton(
                  onPressed: () {
                    cloud.number('score$key', i);
                    if (cloud.id != null) rateOnline(ctx, key, i);
                    Navigator.pop(c);
                    refresh(() {});
                  },
                  child: Text('$i'),
                ),
            ],
          ),
        ],
      ),
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, refresh) {
            void toggle() {
              setState(() {
                if (has(item)) {
                  saved.removeWhere((row) => row['key'] == key);
                } else {
                  saved.insert(0, item);
                  quest('list');
                }
              });
              libraryUpdates.value++;
              cloud.list('saved', saved);
              refresh(() {});
            }

            Widget action(IconData icon, String label, VoidCallback fn) =>
                Expanded(
                  child: box(
                    Column(
                      children: [
                        Icon(icon, size: 19),
                        const SizedBox(height: 5),
                        Text(
                          label,
                          style: const TextStyle(fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                    tap: fn,
                    pad: 10,
                  ),
                );
            return Scaffold(
              body: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Stack(
                    children: [
                      SizedBox(
                        height: MediaQuery.sizeOf(ctx).height * .56,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (heroTag == null)
                              cover(item)
                            else
                              Hero(tag: heroTag, child: cover(item)),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black54,
                                    Colors.transparent,
                                    Colors.black45,
                                    bg,
                                  ],
                                  stops: [0, .28, .6, 1],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black54,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.chevron_left),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 8,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            box(
                              Text(
                                '${item["ongoing"] == true ? "🟢 ОНГОИНГ   ·   " : ""}${item["format"]}'
                                    .toUpperCase(),
                                style: caption.copyWith(
                                  color: Colors.white,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              color: Colors.black54,
                              pad: 6,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              item['title'],
                              style: heading.copyWith(
                                fontSize: 28,
                                height: 1.1,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (item['alt'] != null)
                              Text(
                                item['alt'],
                                style: caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (p.containsKey(cloud.key('score$key')))
                              box(
                                Text('★ ${p.getInt(cloud.key("score$key"))}'),
                                color: const Color(0xff201830),
                                pad: 7,
                              ),
                            if ((item['score'] ?? 0) > 0)
                              Text(
                                '★ ${item["score"]}',
                                style: caption.copyWith(color: gold),
                              ),
                            Text(
                              item['meta'].toString().split('★').first,
                              style: caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          children: [
                            for (final g in (item['genres'] ?? []).take(4))
                              box(
                                Text(
                                  '$g',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: muted,
                                  ),
                                ),
                                pad: 7,
                                radius: 8,
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        OutlinedButton.icon(
                          onPressed: () {
                            love(item);
                            refresh(() {});
                          },
                          icon: Icon(
                            loved(item)
                                ? Icons.favorite
                                : Icons.favorite_outline,
                            color: coral,
                          ),
                          label: Text(
                            loved(item) ? 'В избранном' : 'В избранное',
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => pickList(ctx, cloud, item),
                          icon: const Icon(Icons.bookmarks_outlined),
                          label: const Text('Категория в библиотеке'),
                        ),
                        TitlePanel(
                          details,
                          onPlay: (release) {
                            if (mounted) {
                              remember(release);
                              quest('play');
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            action(
                              has(item)
                                  ? Icons.bookmark
                                  : Icons.bookmark_add_outlined,
                              has(item) ? 'В списке' : 'В список',
                              toggle,
                            ),
                            const SizedBox(width: 7),
                            action(
                              Icons.star_border,
                              'Оценить',
                              () => rate(ctx, refresh),
                            ),
                            const SizedBox(width: 7),
                            action(
                              Icons.download_outlined,
                              'Скачать',
                              () => unavailable(ctx, 'Скачать'),
                            ),
                            const SizedBox(width: 7),
                            action(Icons.ios_share, 'Поделиться', () async {
                              await Clipboard.setData(
                                ClipboardData(text: item['title']),
                              );
                              if (ctx.mounted)
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                    content: Text('Название скопировано'),
                                  ),
                                );
                            }),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: box(
                                const Center(child: Text('⊞  В подборку')),
                                tap: toggle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: box(
                                const Center(
                                  child: Text(
                                    '♧  Смотреть вместе',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                tap: () => pushPage(ctx, RoomPage(item)),
                              ),
                            ),
                          ],
                        ),
                        MoreInfo(item, detail),
                        Comments(item),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget poster(Json row) =>
      Poster(row, has(row), () => detail(row), onSave: () => bookmark(row));

  Widget grid(List<Json> rows, {bool paging = false}) => LayoutBuilder(
    builder: (_, c) {
      final columns = max(3, (c.maxWidth / 145).floor());

      return CustomScrollView(
        key: ValueKey('$tab/$source/$page/$query/$libraryTab'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
            sliver: SliverList.builder(
              itemCount: (rows.length / columns).ceil(),
              itemBuilder: (_, i) => BlueShelf(columns, [
                for (final item in rows.skip(i * columns).take(columns))
                  Poster(
                    item,
                    has(item),
                    () => detail(item),
                    onSave: () => bookmark(item),
                    onShelf: true,
                  ),
              ]),
            ),
          ),
          if (paging)
            SliverToBoxAdapter(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: page > 1 ? () => reload(page - 1) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('Страница $page'),
                  IconButton(
                    onPressed: () => reload(page + 1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
  Widget shelf(String title, List<Json> rows, int target, [Source? next]) =>
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 6, 5),
            child: Row(
              children: [
                Expanded(child: SparkTitle(title)),
                IconButton(
                  onPressed: () => setState(() {
                    tab = target;
                    libraryTab = target == 2 ? 2 : 0;
                    if (next != null) {
                      source = next;

                      clearFilters();
                      fresh = title == 'Новые серии';
                      search.clear();
                      reload(1);
                    }
                  }),
                  icon: const Icon(Icons.chevron_right_rounded, color: lilac),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 252,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: rows.length,
              separatorBuilder: (_, i) => const SizedBox(width: 12),
              itemBuilder: (_, i) =>
                  SizedBox(width: 132, child: poster(rows[i])),
            ),
          ),
        ],
      );

  bool films = false, high = false, fresh = false;
  final carousel = PageController();
  void bookmark(Json item) {
    setState(() {
      if (has(item)) {
        saved.removeWhere((row) => row['key'] == item['key']);
      } else {
        saved.insert(0, item);
        quest('list');
      }
    });
    libraryUpdates.value++;
    cloud.list('saved', saved);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1200),
          content: Text(has(item) ? 'Добавлено в список' : 'Удалено из списка'),
        ),
      );
  }

  void collection() {
    if (saved.isEmpty) {
      select(1);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Моя коллекция')),
          body: PageView.builder(
            controller: PageController(viewportFraction: .83),
            itemCount: saved.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.all(10),
              child: Center(
                child: AspectRatio(
                  aspectRatio: .65,
                  child: Poster(saved[i], true, () => detail(saved[i])),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  int homeMode = 0;
  late Future<List<List<Json>>> charts = loadCharts();
  Future<List<List<Json>>> loadCharts() async {
    try {
      final data = await discover().timeout(const Duration(seconds: 12));
      if (data.first.isNotEmpty) {
        if (mounted) warmArtwork(context, data.first);
        return data;
      }
    } catch (_) {}
    return Future.wait([
      for (int i = 0; i < 4; i++)
        fetch(
          Source.shiki,
          '',
          1,
          order: i == 2 ? 'ranked' : 'popularity',
          status: i == 1
              ? 'ongoing'
              : i == 3
              ? 'anons'
              : null,
        ).timeout(const Duration(seconds: 12)).catchError((_) => <Json>[]),
    ]);
  }

  void shortcuts() {
    final links = [
      (Icons.explore_outlined, 'Каталог'),
      (Icons.shuffle, 'Случайное'),
      (Icons.bookmark_outline, 'Список'),
      (Icons.favorite_outline, 'Избранное'),
      (Icons.person_outline, 'Профиль'),
      (Icons.emoji_events_outlined, 'Квесты'),
      (Icons.notifications_outlined, 'Уведомления'),
      (Icons.group_outlined, 'Друзья'),
      (Icons.manage_accounts_outlined, 'Аккаунт'),
      ...tiles,
    ];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .72,
          child: Column(
            children: [
              const SparkTitle('Быстрый доступ'),
              ValueListenableBuilder<bool>(
                valueListenable: frostMotion,
                builder: (_, value, child) => SwitchListTile(
                  title: const Text('Эффекты Aurora и снег'),
                  secondary: const Icon(Icons.ac_unit, color: skyBlue),
                  value: value,
                  onChanged: (v) {
                    frostMotion.value = v;
                    widget.prefs.setBool('winterMotion', v);
                  },
                ),
              ),

              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(14),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: MediaQuery.sizeOf(ctx).width < 350 ? 2 : 3,
                    mainAxisExtent: 96,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 9,
                  ),
                  itemCount: links.length,
                  itemBuilder: (_, i) {
                    final entry = links[i];
                    return box(
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(entry.$1, color: skyBlue),
                          const SizedBox(height: 6),
                          Flexible(
                            child: Text(
                              entry.$2,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      pad: 8,
                      tap: () {
                        Navigator.pop(ctx);
                        shortcut(entry.$2);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void shortcut(String name) {
    if (member.value['nick'] == null &&
        [
          'Друзья',
          'Чат',
          'Лента',
          'Зрители',
          'Кланы',
          'Вместе',
          'Достижения',
          'Уровни',
          'Косметика',
        ].contains(name)) {
      pushPage(context, const AccountPage());
      return;
    }
    switch (name) {
      case 'Каталог':
        select(1);
      case 'Избранное':
        setState(() {
          tab = 2;
          libraryTab = 1;
        });
      case 'Список':
        select(2);
      case 'Квесты':
        select(3);
      case 'Профиль':
        select(4);
      case 'Уведомления':
        inbox();
      case 'Аккаунт':
        pushPage(context, const AccountPage());
      case 'Друзья':
        pushPage(context, const Talk(title: 'Друзья и подписки'));
      case 'Косметика':
        pushPage(context, Editor(member.value));
      case 'Зрители':
      case 'Кланы':
      case 'Лента':
      case 'Чат':
        pushPage(context, SocialPage(name));
      case 'Битва':
        pushPage(context, Battle(widget.prefs));
      case 'Вместе':
        pushPage(context, RoomPage(history.firstOrNull));
      case 'Моя коллекция':
        collection();
      case 'Случайное':
        charts.then((groups) {
          if (!mounted) return;
          final pool = groups.first;
          if (pool.isNotEmpty) {
            detail(pool[Random().nextInt(pool.length)]);
          } else {
            select(1);
          }
        });
      default:
        chooseMenu(name);
    }
  }

  Widget showcase(
    String title,
    List<Json> rows, {
    bool ranked = false,
    bool dates = false,
    bool voices = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 10, 6),
        child: Row(
          children: [
            Expanded(child: SparkTitle(title)),
            TextButton(
              onPressed: () => pushPage(
                context,
                Scaffold(
                  appBar: AppBar(title: Text(title)),
                  body: ValueListenableBuilder(
                    valueListenable: libraryUpdates,
                    builder: (_, n, c) => grid(rows),
                  ),
                ),
              ),
              child: const Text('Все'),
            ),
          ],
        ),
      ),
      SizedBox(
        height: 285,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          separatorBuilder: (_, i) => const SizedBox(width: 12),
          itemCount: rows.length,
          itemBuilder: (_, i) {
            final item = rows[i];
            return SizedBox(
              width: 132,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: poster(item)),
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xff17294b),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ranked
                          ? '№ ${i + 1}  ·  ${item["year"]}'
                          : voices
                          ? (genresLabel(item).isEmpty
                                ? item['year']
                                : genresLabel(item))
                          : dates
                          ? (item['premiere'] ?? 'Дата уточняется')
                          : '',
                      style: caption.copyWith(color: skyBlue),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
  final libraryUpdates = ValueNotifier(0);
  Color quickTint(String label) => switch (label) {
    'Друзья' => const Color(0xff55edce),
    'История' => const Color(0xff69a7ff),
    'Чат' => const Color(0xffc09aff),
    'Кланы' => const Color(0xff999bff),
    'Квесты' => gold,
    'Избранное' => const Color(0xffff7699),
    _ => ice,
  };
  Widget header() => SafeArea(
    bottom: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 10, 6),
      child: Row(
        children: [
          GestureDetector(onTap: shortcuts, child: const LuxPet(size: 36)),
          const SizedBox(width: 4),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ani',
                    style: TextStyle(fontFamily: 'Dela', fontSize: 18),
                  ),
                  iceText(
                    'Lux',
                    const TextStyle(fontFamily: 'Dela', fontSize: 18),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Поиск',
            onPressed: () => select(1),
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            tooltip: 'Уведомления',
            onPressed: inbox,
            icon: Badge(
              isLabelVisible: alerts.isNotEmpty || buildNumber > 16,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          const AccountButton(compact: true),
        ],
      ),
    ),
  );
  Widget home() => Stack(
    children: [
      Positioned.fill(
        child: FutureBuilder<List<List<Json>>>(
          future: charts,
          builder: (_, snap) {
            final groups = snap.data;
            final popular = groups?.first ?? <Json>[];

            final picks = personal(
              cloud,
              groups?.take(3).expand((g) => g).toList() ?? [],
              cycle,
            );
            return RefreshIndicator(
              onRefresh: () async {
                setState(() {
                  cycle++;
                  schedule = calendar()..ignore();
                  books = mangaList()..ignore();
                  charts = loadCharts();
                  feed = loadFeed();
                  recent = recentTitles();
                  rankKey++;
                  month = rankedPlays(false);
                  allTime = rankedPlays(true);
                });
                if (carousel.hasClients) carousel.jumpToPage(0);
                await charts;
              },
              child: ListView(
                key: const PageStorageKey('home'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 30),
                children: [
                  FutureBuilder<List<List<Json>>>(
                    future: feed,
                    builder: (_, releases) {
                      if (!releases.hasData) return const AuroraLoading(520);
                      final top = featured(releases.requireData, popular);
                      if (top.isEmpty)
                        return Notice(
                          'error_state',
                          'Нет доступных озвучек',
                          button: TextButton(
                            onPressed: () => setState(() => feed = loadFeed()),
                            child: const Text('Повторить'),
                          ),
                        );
                      return Column(
                        children: [
                          if (top.isNotEmpty) ...[
                            SizedBox(
                              height:
                                  (MediaQuery.sizeOf(context).height * .68)
                                      .clamp(485.0, 680.0) +
                                  max(
                                        0.0,
                                        MediaQuery.textScalerOf(
                                              context,
                                            ).scale(26) -
                                            26,
                                      ) *
                                      9,
                              child: PageView.builder(
                                controller: carousel,
                                onPageChanged: (i) {
                                  if (i + 1 < top.length)
                                    warmArtwork(context, [top[i + 1]]);
                                },
                                itemCount: top.length,
                                key: const PageStorageKey('recommendations'),
                                itemBuilder: (_, i) => AuroraSlide(
                                  carousel,
                                  i,
                                  Feature(
                                    top[i],
                                    heroTag: 'featured-${top[i]["key"]}',
                                    open: () => detail(
                                      top[i],
                                      heroTag: 'featured-${top[i]["key"]}',
                                    ),
                                    watch: () => watch(top[i]),
                                    saved: has(top[i]),
                                    favorite: loved(top[i]),
                                    onFavorite: () => love(top[i]),
                                    save: () => bookmark(top[i]),
                                  ),
                                ),
                              ),
                            ),
                            if (top.length > 1) LuxOrbit(carousel, top.length),
                            if (launching) const LinearProgressIndicator(),
                          ],
                        ],
                      );
                    },
                  ),
                  if (history.isNotEmpty)
                    shelf('Продолжить просмотр', history, 2),
                  BookHistory(cloud),
                  ListTile(
                    title: const Text('Открыть в AniLux', style: heading),
                    trailing: TextButton(
                      onPressed: shortcuts,
                      child: const Text('Все функции →'),
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        for (final e in [
                          (Icons.shuffle, 'Случайное'),
                          (Icons.people_outline, 'Друзья'),
                          (Icons.forum_outlined, 'Чат'),
                          (Icons.emoji_events_outlined, 'Квесты'),
                          (Icons.history, 'История'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ActionChip(
                              avatar: Icon(
                                e.$1,
                                color: quickTint(e.$2),
                                size: 18,
                              ),
                              label: Text(e.$2),
                              onPressed: () => shortcut(e.$2),
                            ),
                          ),
                      ],
                    ),
                  ),
                  personalized(picks),
                  if (popular.isNotEmpty)
                    showcase('Сейчас популярно', popular, ranked: true),
                  Schedule(schedule, detail),
                  if (groups != null && groups[2].isNotEmpty)
                    showcase('Лучшие аниме', groups[2], ranked: true),
                  const ListTile(
                    title: Text(
                      'Под настроение',
                      style: TextStyle(
                        fontFamily: 'Unbounded',
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        for (final e in {
                          'Лёгкий вечер': 'Комедия',
                          'Влюбиться': 'Романтика',
                          'В другой мир': 'Фэнтези',
                          'Загадка': 'Детектив',
                        }.entries)
                          Glow(e.key, Icons.auto_awesome, false, () {
                            clearFilters();
                            genre = e.value;
                            search.clear();
                            tab = 1;
                            reload(1);
                          }),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
                    child: SparkTitle('Жанры'),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        for (final name in {
                          'Романтика',
                          'Экшен',
                          'Фэнтези',
                          'Комедия',
                          ...genreIds.keys,
                        })
                          Glow(
                            name,
                            name == 'Романтика'
                                ? Icons.favorite_border
                                : Icons.tag,
                            genre == name,
                            () {
                              source = Source.shiki;
                              clearFilters();
                              genre = name;
                              search.clear();
                              tab = 1;
                              reload(1);
                            },
                          ),
                      ],
                    ),
                  ),
                  if (groups != null) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 12, 6, 14),
                      child: Row(
                        children: [
                          for (final (i, name) in categories.indexed)
                            Glow(
                              name,
                              [
                                Icons.local_fire_department_outlined,
                                Icons.visibility_outlined,
                                Icons.workspace_premium_outlined,
                                Icons.calendar_month_outlined,
                              ][i],
                              homeMode == i,
                              () => setState(() => homeMode = i),
                            ),
                        ],
                      ),
                    ),
                    if (homeMode == 1)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Популярные онгоинги · статус «Смотрю»',
                          style: caption,
                        ),
                      ),
                    if (groups[homeMode].isNotEmpty)
                      SizedBox(
                        height: 268,
                        child: ListView.separated(
                          key: ValueKey(homeMode),
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: groups[homeMode].length,
                          separatorBuilder: (_, i) => const SizedBox(width: 12),
                          itemBuilder: (_, i) {
                            final item = groups[homeMode][i];
                            return SizedBox(
                              width: 126,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: poster(item)),
                                  if (homeMode == 1 &&
                                      (item['viewers'] ?? 0) > 0)
                                    Text(
                                      'Смотрят  ${item["viewers"]}',
                                      style: caption.copyWith(color: skyBlue),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      )
                    else
                      const Notice('empty_search', 'Подборка пока пуста'),
                  ],
                  FutureBuilder<List<Json>>(
                    future: recent,
                    builder: (_, s) => s.hasData && s.requireData.isNotEmpty
                        ? showcase('Новинки сезона', s.requireData, dates: true)
                        : const SizedBox.shrink(),
                  ),
                  FutureBuilder<List<List<Json>>>(
                    future: feed,
                    builder: (_, s) {
                      if (!s.hasData)
                        return const Center(
                          child: LuxPet(walking: true, size: 84),
                        );
                      final lists = s.requireData;
                      final mixed = mixReleases(lists);
                      return Column(
                        children: [
                          if (mixed.isNotEmpty)
                            showcase('Всё новое', mixed, voices: true),
                        ],
                      );
                    },
                  ),
                  if (groups != null && groups[3].isNotEmpty)
                    showcase('Скоро выйдут', groups[3], dates: true),
                  for (final lifetime in [false, true])
                    FutureBuilder<List<Json>>(
                      future: lifetime ? allTime : month,
                      builder: (_, snap) {
                        final label = lifetime
                            ? 'Смотрят за всё время'
                            : 'Смотрят в этом месяце';
                        if (snap.hasData && snap.requireData.isNotEmpty)
                          return showcase(
                            label,
                            snap.requireData,
                            voices: true,
                          );
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SparkTitle(label),
                              const SizedBox(height: 6),
                              Text(
                                snap.hasData
                                    ? 'В AniLux пока нет данных о просмотрах'
                                    : 'Загружаем статистику…',
                                style: caption,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  FutureBuilder<List<Json>>(
                    future: books,
                    builder: (_, s) => s.hasData && s.requireData.isNotEmpty
                        ? Column(
                            children: [
                              ListTile(
                                title: const Text(
                                  'Популярная манга',
                                  style: heading,
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => select(5),
                              ),
                              for (final row in s.requireData.take(3))
                                bookTile(
                                  row,
                                  () => openBook(context, cloud, row),
                                ),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                  ListTile(
                    leading: const Icon(Icons.forum),
                    title: const Text('Сообщество', style: heading),
                    subtitle: const Text('Лента, обсуждения и общий чат'),
                    onTap: () => shortcut('Лента'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.emoji_events),
                    title: const Text('Квесты и достижения', style: heading),
                    onTap: () => select(3),
                    trailing: IconButton(
                      onPressed: () => shortcut('Достижения'),
                      icon: const Icon(Icons.military_tech),
                    ),
                  ),
                  WatchTop(key: ValueKey(rankKey)),
                ],
              ),
            );
          },
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xec070b14), Color(0x22070b14)],
            ),
          ),
          child: header(),
        ),
      ),
    ],
  );
  String? genre;
  String sort = 'popularity';
  bool soon = false;
  static const sorts = {
    'popularity': 'Популярность',
    'ranked': 'Рейтинг',
    'aired_on': 'Сначала новые',
    'name': 'По названию',
  };
  void clearFilters() {
    ongoing = films = high = fresh = soon = false;
    year = null;
    minimum = null;
    released = false;
    genre = null;
    sort = 'popularity';
  }

  void mode(int i) {
    clearFilters();
    source = Source.shiki;
    if (i == 2) sort = 'aired_on';
    ongoing = i == 1;
    fresh = i == 2;
    soon = i == 3;
    reload(1);
  }

  Future<void> genres(List<Json> raw) async {
    final options = source == Source.shiki
        ? genreIds.keys.toList()
        : raw
              .expand(
                (v) =>
                    (v['genres'] as List?)?.whereType<String>() ?? <String>[],
              )
              .where((s) => s.trim().isNotEmpty)
              .toSet()
              .toList();
    if (options.isEmpty) {
      feedbackMessage(context, 'У источника нет жанров. Выберите Shikimori.');
      return;
    }
    final name = await pickGenre(context, options..sort());
    if (!mounted || name == null) return;
    genre = name.isEmpty ? null : name;
    if (source == Source.shiki) {
      reload(1);
    } else {
      setState(() {});
    }
  }

  void sortBy() => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            source == Source.shiki ? 'Сортировка' : 'Сортировка на странице',
            style: heading,
          ),
          for (final option in sorts.entries)
            ListTile(
              title: Text(option.value),
              trailing: sort == option.key
                  ? const Icon(Icons.check_circle, color: skyBlue)
                  : null,
              onTap: () {
                Navigator.pop(c);
                sort = option.key;
                if (source == Source.shiki) {
                  reload(1);
                } else {
                  setState(() {});
                }
              },
            ),
        ],
      ),
    ),
  );
  Widget catalog() => FutureBuilder<List<Json>>(
    future: result,
    builder: (_, snap) {
      final ready = snap.connectionState == ConnectionState.done;
      final raw = ready ? snap.data ?? <Json>[] : <Json>[];
      final rows = raw
          .where(
            (r) =>
                source == Source.shiki ||
                ((genre == null ||
                        (r['genres'] as List?)?.contains(genre) == true) &&
                    (!high || r['score'] >= 9) &&
                    (!films ||
                        [
                          'MOVIE',
                          'ФИЛЬМ',
                          'ПОЛНОМЕТРАЖНЫЙ',
                        ].contains(r['format']))),
          )
          .toList();
      if (source != Source.shiki) {
        if (sort == 'ranked')
          rows.sort((a, b) => b['score'].compareTo(a['score']));
        if (sort == 'aired_on')
          rows.sort((a, b) => b['year'].compareTo(a['year']));
        if (sort == 'name')
          rows.sort((a, b) => a['title'].compareTo(b['title']));
      }
      final pages =
          query.isEmpty || source == Source.list || source == Source.shiki;
      final popular =
          source == Source.shiki && !ongoing && !soon && sort == 'popularity';
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 5),
            child: Row(
              children: [
                const Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Каталог', style: heading),
                  ),
                ),
                IconButton(
                  tooltip: 'Календарь',
                  onPressed: () => pushPage(
                    context,
                    Scaffold(
                      appBar: AppBar(title: const Text('Расписание')),
                      body: SingleChildScrollView(
                        child: Schedule(schedule, detail, compact: false),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.calendar_month),
                ),
                IconButton(
                  tooltip: 'Фильтры и история поиска',
                  onPressed: filters,
                  icon: const Icon(Icons.filter_list),
                ),
                IconButton(
                  tooltip: 'Случайное из найденного',
                  onPressed: rows.isEmpty
                      ? null
                      : () => detail(rows[Random().nextInt(rows.length)]),
                  icon: const Icon(Icons.shuffle_rounded),
                ),
                IconButton(
                  tooltip: 'Сортировка',
                  onPressed: sortBy,
                  icon: const Icon(Icons.tune_rounded, color: skyBlue),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: TextField(
              controller: search,
              onChanged: (v) {
                debounce?.cancel();
                debounce = Timer(const Duration(milliseconds: 520), () {
                  if (mounted && tab == 1) reload(1);
                });
              },
              onSubmitted: (_) => searchNow(),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Найти аниме',
                contentPadding: EdgeInsets.zero,
                prefixIcon: IconButton(
                  onPressed: searchNow,
                  icon: const Icon(Icons.search),
                ),
                suffixIcon: ValueListenableBuilder(
                  valueListenable: search,
                  builder: (_, v, child) => v.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          onPressed: () {
                            search.clear();
                            reload(1);
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ),
          ),
          if (search.text.trim().isNotEmpty && rows.isNotEmpty)
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final r in rows.take(5))
                    TextButton(
                      onPressed: () {
                        search.text = titleOnly(r);
                        searchNow();
                        detail(r);
                      },
                      child: Text(titleOnly(r)),
                    ),
                ],
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(14, 14, 6, 13),
            child: Row(
              children: [
                Glow(
                  'Популярное',
                  Icons.local_fire_department_rounded,
                  popular,
                  () => mode(0),
                ),
                Glow(
                  'Сейчас выходит',
                  Icons.play_circle_outline,
                  ongoing,
                  () => mode(1),
                ),
                Glow('Новинки', Icons.bolt, fresh, () => mode(2)),
                Glow('Скоро', Icons.calendar_month, soon, () => mode(3)),
                Glow('Оценка 9+', Icons.star_outline, high, () {
                  high = !high;
                  reload(1);
                }),
                Glow('Фильмы', Icons.movie_outlined, films, () {
                  films = !films;
                  reload(1);
                }),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => genres(raw),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.category_outlined,
                          color: skyBlue,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            genre ?? 'Все жанры',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.expand_more, size: 18),
                      ],
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: sortBy,
                  icon: const Icon(Icons.swap_vert, size: 17),
                  label: Text(
                    sorts[sort]!,
                    style: const TextStyle(color: skyBlue),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: !ready
                ? const Center(child: LuxPet(walking: true))
                : snap.hasError
                ? Notice(
                    'error_state',
                    'Каталог сейчас недоступен',
                    button: FilledButton(
                      onPressed: () => reload(page),
                      child: const Text('Повторить'),
                    ),
                  )
                : rows.isEmpty
                ? Notice(
                    'empty_search',
                    'Ничего не найдено',
                    button: Wrap(
                      children: [
                        if (page > 1)
                          TextButton(
                            onPressed: () => reload(page - 1),
                            child: const Text('Назад'),
                          ),
                        TextButton(
                          onPressed: () {
                            search.clear();
                            clearFilters();
                            reload(1);
                          },
                          child: const Text('Сбросить'),
                        ),
                        if (pages && raw.isNotEmpty)
                          TextButton(
                            onPressed: () => reload(page + 1),
                            child: const Text('Дальше'),
                          ),
                      ],
                    ),
                  )
                : grid(rows, paging: pages),
          ),
        ],
      );
    },
  );
  void chooseMenu(String name) {
    switch (name) {
      case 'Интересы':
        chooseGenres();
      case 'Настройки':
        shortcuts();
      case 'Квесты':
        select(3);
      case 'Уведомления':
        inbox();
      case 'История':
      case 'Моя коллекция':
        setState(() {
          tab = 2;
          libraryTab = name == 'История' ? 2 : 0;
        });
      case 'Достижения':
      case 'Уровни':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const Awards()),
        );
      case 'Боевой пропуск':
      case 'Ежедневный вход':
        setState(() {
          tab = 3;
          pass = name == 'Боевой пропуск';
        });
      default:
        unavailable(context, name);
    }
  }

  void select(int i) {
    setState(() {
      tab = i;
      pass = false;
      libraryTab = 0;
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: tab == 0,
    onPopInvokedWithResult: (popped, result) {
      if (!popped) select(0);
    },
    child: Scaffold(
      resizeToAvoidBottomInset: tab != 1,
      body: SafeArea(
        top: tab != 0,
        bottom: false,
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 190),
          child: KeyedSubtree(
            key: ValueKey(tab),
            child: switch (tab) {
              5 => MangaHome(cloud),

              0 => WinterSky(home()),
              1 => catalog(),
              2 => Column(
                children: [
                  Wrap(
                    children: [
                      TextButton.icon(
                        onPressed: () =>
                            pushPage(context, ShelfPage(cloud, false, detail)),
                        icon: const Icon(Icons.movie_outlined),
                        label: const Text('Мои аниме'),
                      ),
                      TextButton.icon(
                        onPressed: () => pushPage(
                          context,
                          ShelfPage(
                            cloud,
                            true,
                            (r) => openBook(context, cloud, r),
                          ),
                        ),
                        icon: const Icon(Icons.book_outlined),
                        label: const Text('Моя манга'),
                      ),
                    ],
                  ),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(12, 14, 8, 14),
                    child: Row(
                      children: [
                        for (final (i, t) in [
                          'Список',
                          'Избранное',
                          'История',
                        ].indexed)
                          Glow(
                            t,
                            [
                              Icons.bookmark_outline,
                              Icons.favorite_outline,
                              Icons.history,
                            ][i],
                            libraryTab == i,
                            () => setState(() => libraryTab = i),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Builder(
                      builder: (_) {
                        final rows = [saved, favorites, history][libraryTab];
                        return rows.isEmpty
                            ? Notice(
                                'empty_list',
                                [
                                  'Список пуст',
                                  'В избранном пока пусто',
                                  'История пуста',
                                ][libraryTab],
                              )
                            : grid(rows);
                      },
                    ),
                  ),
                ],
              ),
              4 => Hub(widget.prefs, chooseMenu, history.firstOrNull, () {
                if (history.isNotEmpty) detail(history.first);
              }, detail: detail),
              _ => Quests(widget.prefs, pass, key: ValueKey(pass)),
            },
          ),
        ),
      ),
      bottomNavigationBar: LuxBar(tab, select),
    ),
  );
}
