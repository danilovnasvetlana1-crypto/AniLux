import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'window_search.dart';
import 'globe.dart';
import 'snow_draw.dart';
import 'ice_ui.dart';
import 'showcase.dart';
import 'search.dart';

import 'dart:async';
import 'shelves.dart';
import 'schedule.dart';
import 'resume.dart';
import 'explore.dart';
import 'work.dart';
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
import 'community.dart';
import 'design.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show SystemChrome, SystemUiMode, SystemUiOverlayStyle;
import 'package:shared_preferences/shared_preferences.dart';
import 'player.dart';
import 'catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  monitorFrames();
  PaintingBinding.instance.imageCache.maximumSizeBytes = 64 << 20;
  await connectAccount();
  listenAccount();
  final prefs = await SharedPreferences.getInstance();
  saveTraffic.value = prefs.getBool('lowData') ?? false;
  snowEnabled.value = prefs.getBool('snowEnabled') ?? true;
  frostMotion.value = prefs.getBool('winterMotion') ?? true;
  snowDay.value = prefs.getBool('snowDay') ?? false;
  globeEnabled.value = prefs.getBool('globe') ?? true;
  final visits = prefs.getStringList('visits') ?? [];
  if (!visits.contains(today())) {
    await prefs.setStringList('visits', [...visits, today()]);
    await prefs.setInt('coins', (prefs.getInt('coins') ?? 0) + 10);
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    showRecovery();
  });
  runApp(
    ValueListenableBuilder<bool>(
      valueListenable: snowDay,
      builder: (_, light, child) => MaterialApp(
        navigatorKey: appNavigation,
        builder: (context, child) => ValueListenableBuilder<bool>(
          valueListenable: frostMotion,
          child: child,
          builder: (context, enabled, content) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations:
                  !enabled || MediaQuery.disableAnimationsOf(context),
            ),
            child: ForegroundMotion(child: SnowTaps(content!)),
          ),
        ),
        debugShowCheckedModeBanner: false,
        title: 'AniLux',
        theme: light ? dayTheme : theme,
        themeAnimationDuration:
            WidgetsBinding
                .instance
                .platformDispatcher
                .accessibilityFeatures
                .disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 240),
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
  late final lifecycle = AppLifecycleListener(
    onPause: () {
      rotation?.cancel();
      midnight?.cancel();
    },

    onResume: () {
      checkDay();
      rotate();
      refreshCloud();
    },
  );
  List<Json> alerts = [];
  int buildNumber = 0;
  void refreshCloud() {
    if (mounted && activePlayers == 0)
      setState(() => schedule = calendar()..ignore());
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
    checkDay();
    rotate();
    for (final k in ['popular', 'libria', 'vost']) {
      final old = cloud.key('cache.$k');
      if (widget.prefs.containsKey(old)) widget.prefs.remove(old);
    }
    final savedFilters = widget.prefs.getString(cloud.key('catalogPrefs'));
    if (savedFilters != null) {
      final f = jsonDecode(savedFilters);
      genre = f['genre'];
      year = f['year'];
      minimum = f['score'];
      sort = f['sort'] ?? 'popularity';
      high = f['high'] == true;
      films = f['films'] == true;
      released = f['released'] == true;
      ongoing = f['ongoing'] == true;
      soon = f['soon'] == true;
      fresh = f['fresh'] == true;
      listView = f['list'] == true;
      denseCatalog = f['dense'] == true;
      hideDone = f['hide'] == true;
      exclude = f['exclude'];
      format = f['type'];
      length = f['length'];
      duration = f['duration'];
      studio = f['studio'] ?? '';
      season = f['season'];
      rating = f['rating'];
    }
    cloud.changes.addListener(restored);
    cloud.sync(pull: true).then((_) => checkAlerts());
    latestBuild()
        .then((n) {
          if (mounted) {
            setState(() => buildNumber = n);
            inboxRevision.value++;
          }
        })
        .catchError((_) {});
  }

  final scroll = ScrollController();
  Timer? rotation, midnight;
  String bannerDay = today();
  void checkDay() {
    midnight?.cancel();
    final now = DateTime.now();
    midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      checkDay,
    );
    if (bannerDay == today()) return;
    bannerDay = today();
    if (carousel.hasClients) carousel.jumpToPage(0);
    setState(() {
      feed = loadFeed();
    });
    rotate();
  }

  List<Json> daily(List<List<Json>> sources, List<Json> popular, bool ready) {
    final key = cloud.key('banner39');
    final previous = widget.prefs.getStringList(key) ?? <String>[];
    final pool = mixReleases(
      sources,
    ).where((v) => playable(v) && (v['photo'] ?? '').isNotEmpty).toList();
    if (pool.isEmpty) return [];
    final byKey = {for (final r in pool) r['key']: r};
    final picks = previous.firstOrNull == bannerDay
        ? [
            for (final id in previous.skip(1))
              if (byKey[id] != null) byKey[id]!,
          ]
        : <Json>[];
    if (picks.length >= 8) return picks;
    final random = Random(int.parse(bannerDay.replaceAll('-', '')));
    final suggested = featured(sources, popular)..shuffle(random);
    pool.shuffle(random);
    for (final row in [...suggested.take(3), ...pool]) {
      if (picks.length >= 8) break;
      if (!picks.any((v) => identityOf(v) == identityOf(row))) picks.add(row);
    }
    if (ready &&
        (previous.firstOrNull != bannerDay ||
            previous.length != picks.length + 1)) {
      widget.prefs.setStringList(key, [
        bannerDay,
        for (final v in picks) v['key'] as String,
      ]);
    }
    return picks;
  }

  Future<void> randomTitle(List<Json> rows) async {
    final key = cloud.key('lastDraw39');
    final first = drawNext(rows, widget.prefs.getString(key), Random());
    if (first == null) {
      feedbackMessage(context, 'Других аниме нет. Измените фильтры.');
      return;
    }
    void record(Json v) {
      widget.prefs.setString(key, identityOf(v));
    }

    record(first);
    final choice = await showGeneralDialog<Json>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Закрыть',
      barrierColor: const Color(0xde020812),
      transitionDuration: Duration.zero,
      pageBuilder: (_, animation, secondary) => SnowDraw(rows, first, record),
    );
    if (choice != null && mounted) await watch(choice);
  }

  String? warmed;
  void warmNeighbors(List<Json> rows, int index) {
    if (rows.length < 2) return;
    final nearby = {
      for (final delta in [1, -1, 2, -2])
        if (index + delta >= 0 && index + delta < rows.length)
          rows[index + delta],
    }.toList();
    final signature = nearby.map((r) => r['photo']).join('|');
    if (signature == warmed) return;
    warmed = signature;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && tab == 0 && signature == warmed && carousel.hasClients)
        warmArtwork(context, nearby);
    });
  }

  int banners = 0;
  void rotate() {
    rotation?.cancel();
    rotation = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted ||
          tab != 0 ||
          !frostMotion.value ||
          MediaQuery.disableAnimationsOf(context) ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          ModalRoute.of(context)?.isCurrent != true ||
          carousel.positions.length != 1 ||
          banners < 2 ||
          homeBusy.value ||
          carousel.position.isScrollingNotifier.value ||
          !scroll.hasClients ||
          scroll.offset > 260)
        return;
      final next = (positionOf(carousel).round() + 1) % banners;
      if (next == 0) {
        carousel.jumpToPage(0);
        return;
      }
      carousel.animateToPage(
        next,
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  final inboxRevision = ValueNotifier(0);
  bool checking = false;
  Future<void> checkAlerts() async {
    if (!mounted || checking || activePlayers > 0) return;
    checking = true;
    final news = <Json>[];
    if ((widget.prefs.getInt(cloud.key('notify')) ?? 1) == 0) {
      setState(() {
        checking = false;
        alerts = [];
      });
      return;
    }

    for (final item in {
      for (final r in [
        ...history.where((r) => r['ongoing'] == true),
        ...saved,
      ].where(playable))
        r['key']: r,
    }.values.take(12)) {
      if (!mounted ||
          activePlayers > 0 ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed)
        break;
      try {
        final count = (await episodes(
          item,
        ).timeout(const Duration(seconds: 8))).length;
        final k = cloud.key('known.${item["key"]}');
        final previous = widget.prefs.getInt(k);
        if (count > 0 && previous == null) widget.prefs.setInt(k, count);
        final old = widget.prefs.getInt(cloud.key('count:${item["key"]}'));
        if (old != null &&
            count > old &&
            widget.prefs.getInt(cloud.key('done:${item["key"]}')) == 1) {
          cloud.number('new:${item["key"]}', 1, send: false);
          cloud.number('count:${item["key"]}', count, send: false);
          cloud.number('last:${item["key"]}', old, send: false);
          cloud.number('done:${item["key"]}', 0);
        }
        if (previous != null && count > previous)
          news.add({...item, 'newCount': count});
      } catch (_) {}
    }
    if (mounted)
      setState(() {
        checking = false;
        alerts = news;
        inboxRevision.value++;
      });
  }

  void inbox() {
    bool unread = false;
    final key = cloud.key('archiveInbox');
    final archive = (widget.prefs.getStringList(key) ?? [])
        .map((e) => jsonDecode(e) as Json)
        .where((r) => r['at'] == null)
        .toList();
    void mark(Json r) {
      if (r['at'] != null) {
        cloud.number('seenAir:${r["key"]}', r['at']);
      } else {
        widget.prefs.setInt(cloud.key('known.${r["key"]}'), r['newCount']);
      }
    }

    final prefs = widget.prefs;
    String flag(String id) => cloud.key('notice.$id');
    String observed(String id) {
      final k = flag('first.$id');
      final time = prefs.getInt(k) ?? DateTime.now().millisecondsSinceEpoch;
      if (!prefs.containsKey(k)) prefs.setInt(k, time);
      return 'Замечено ${stamp(DateTime.fromMillisecondsSinceEpoch(time))}';
    }

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (ctx) => StatefulBuilder(
          builder: (context, update) => ListenableBuilder(
            listenable: Listenable.merge([inboxRevision, cloud.status]),
            builder: (_, child) {
              final notices =
                  <
                    ({
                      String id,
                      String group,
                      String title,
                      IconData icon,
                      String action,
                      VoidCallback go,
                    })
                  >[
                    if (buildNumber > 29)
                      (
                        id: 'version.$buildNumber',
                        group: 'Приложение',
                        title: 'Новая версия AniLux · сборка $buildNumber',
                        icon: Icons.system_update,
                        action: 'Сборки',
                        go: () {
                          openUpdates();
                        },
                      ),
                    if (cloud.id != null) ...[
                      (
                        id: 'sync',
                        group: 'Аккаунт',
                        title: cloud.status.value,
                        icon: Icons.cloud_sync,
                        action: 'Обновить',
                        go: () {
                          refreshCloud();
                          Navigator.pop(ctx);
                        },
                      ),
                      (
                        id: 'import',
                        group: 'Аккаунт',
                        title: 'Импорт данных гостя',
                        icon: Icons.person_add_alt,
                        action: 'Перенести',
                        go: () async {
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
                      ),
                    ],
                  ];
              final visible = notices
                  .where(
                    (n) => (prefs.getInt(flag(n.id)) ?? 0) < (unread ? 1 : 2),
                  )
                  .toList();
              Widget section(String name, IconData icon) => Padding(
                padding: const EdgeInsets.only(top: 22, bottom: 10),
                child: Row(
                  children: [
                    Icon(icon, color: accentInk),
                    const SizedBox(width: 10),
                    Expanded(child: Text(name, style: heading)),
                  ],
                ),
              );
              Widget card(
                String title,
                String time,
                IconData icon,
                bool fresh,
                String action,
                VoidCallback go,
              ) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: accentInk.withValues(alpha: fresh ? .42 : .16),
                  ),
                  gradient: LinearGradient(
                    colors: [
                      accentInk.withValues(alpha: fresh ? .17 : .08),
                      accentInk.withValues(alpha: .025),
                    ],
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  onTap: go,
                  leading: Badge(
                    isLabelVisible: fresh,
                    backgroundColor: accentInk,
                    child: CircleAvatar(
                      backgroundColor: accentInk.withValues(alpha: .12),
                      child: Icon(icon, color: accentInk),
                    ),
                  ),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(time, style: secondaryLabel),
                      TextButton.icon(
                        onPressed: go,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: Text(action),
                      ),
                    ],
                  ),
                ),
              );
              return Scaffold(
                appBar: AppBar(
                  leading: const BackButton(),
                  actions: [
                    TextButton(
                      onPressed: () {
                        for (final r in alerts) {
                          mark(r);
                        }
                        for (final n in notices) {
                          prefs.setInt(flag(n.id), 2);
                        }
                        prefs.remove(key);
                        setState(() => alerts.clear());
                        update(() => archive.clear());
                      },
                      child: const Text('Очистить'),
                    ),
                  ],
                ),
                body: SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    children: [
                      Text(
                        'Уведомления',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final only in [false, true])
                            ChoiceChip(
                              label: Text(only ? 'Непрочитанные' : 'Все'),
                              selected: only == unread,
                              onSelected: (_) => update(() => unread = only),
                            ),
                        ],
                      ),
                      if (alerts.isNotEmpty || (!unread && archive.isNotEmpty))
                        section('Новые серии', Icons.play_circle_outline),
                      for (final r in [...alerts, if (!unread) ...archive])
                        card(
                          r['title'],
                          r['at'] != null
                              ? 'Эфир · ${stamp(air(r))}'
                              : 'Доступно серий ${r["newCount"]} · ${observed("series.${r['key']}.${r['newCount']}")}',
                          r['at'] != null ? Icons.event : Icons.play_arrow,
                          alerts.contains(r),
                          'Открыть',
                          () {
                            if (alerts.contains(r)) {
                              mark(r);
                              archive.insert(0, r);
                              prefs.setStringList(
                                key,
                                archive
                                    .take(80)
                                    .map((e) => jsonEncode(e))
                                    .toList(),
                              );
                              setState(() => alerts.remove(r));
                            }
                            Navigator.pop(ctx);
                            detail(r);
                          },
                        ),
                      for (final group in ['Приложение', 'Аккаунт'])
                        if (visible.any((n) => n.group == group)) ...[
                          section(
                            group,
                            group == 'Приложение'
                                ? Icons.ac_unit
                                : Icons.person_outline,
                          ),
                          for (final n in visible.where(
                            (n) => n.group == group,
                          ))
                            card(
                              n.title,
                              observed(n.id),
                              n.icon,
                              !prefs.containsKey(flag(n.id)),
                              n.action,
                              () {
                                prefs.setInt(flag(n.id), 1);
                                update(() {});
                                n.go();
                              },
                            ),
                        ],
                      if (visible.isEmpty &&
                          alerts.isEmpty &&
                          (unread || archive.isEmpty)) ...[
                        const SizedBox(height: 24),
                        const Center(child: LuxPet(size: 96)),
                        Text(
                          checking
                              ? 'Проверяем серии…'
                              : unread
                              ? 'Всё прочитано'
                              : 'Уведомлений пока нет',
                          textAlign: TextAlign.center,
                          style: heading,
                        ),
                      ],
                      const SizedBox(height: 24),
                      const Divider(),
                      Wrap(
                        children: [
                          if (cloud.id == null)
                            TextButton(
                              onPressed: () {
                                refreshCloud();
                                Navigator.pop(ctx);
                              },
                              child: Text(cloud.status.value),
                            ),
                          for (final n in notices.where(
                            (n) =>
                                n.group == 'Аккаунт' &&
                                prefs.getInt(flag(n.id)) == 2,
                          ))
                            TextButton(onPressed: n.go, child: Text(n.title)),
                        ],
                      ),
                      SwitchListTile(
                        title: const Text('Проверять выпуски при входе'),
                        value:
                            (widget.prefs.getInt(cloud.key('notify')) ?? 1) ==
                            1,
                        onChanged: (v) {
                          cloud.number('notify', v ? 1 : 0);
                          Navigator.pop(ctx);
                          checkAlerts();
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  late Future<List<Json>> schedule = calendar()..ignore();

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
    sheetAnimationStyle: sheetMotion(context),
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
                dropdown(
                  'Сезон',
                  const ['Зима', 'Весна', 'Лето', 'Осень'],
                  season,
                  (v) => refresh(() => season = v),
                ),
                if (season != null && year == null)
                  Text(
                    'Сезон ${DateTime.now().year} года',
                    style: secondaryLabel,
                  ),
                dropdown(
                  'Исключить жанр',
                  genreIds.keys.toList(),
                  exclude,
                  (v) => refresh(() => exclude = v),
                ),
                dropdown(
                  'Формат',
                  const ['TV', 'OVA', 'ONA', 'MOVIE', 'SPECIAL'],
                  format,
                  (v) => refresh(() => format = v),
                ),
                dropdown(
                  'Количество серий',
                  const ['До 12 серий', '13–26 серий', 'Больше 26'],
                  length,
                  (v) => refresh(() => length = v),
                ),
                dropdown(
                  'Длительность',
                  const ['До 20 минут', '20–40 минут', 'Больше 40 минут'],
                  duration,
                  (v) => refresh(() => duration = v),
                ),
                dropdown(
                  'Возрастная категория',
                  const ['G', 'PG', 'PG_13'],
                  rating,
                  (v) => refresh(() => rating = v),
                ),
                TextFormField(
                  initialValue: studio,
                  onChanged: (v) => studio = v.trim(),
                  decoration: const InputDecoration(labelText: 'Студия'),
                ),
                CheckboxListTile(
                  title: const Text('Скрыть просмотренные'),
                  value: hideDone,
                  onChanged: (v) => refresh(() => hideDone = v!),
                ),
                TextButton(
                  onPressed: () {
                    clearFilters();
                    Navigator.pop(ctx);
                    reload(1);
                  },
                  child: const Text('Сбросить фильтры'),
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
    final candidates = cache.read('popular').take(8);
    final liked = cloud.rows('seeds').map((r) => r['key']).toSet();
    final selected = cloud.rows('genres').map((e) => e['key']).toSet();
    showModalBottomSheet(
      sheetAnimationStyle: sheetMotion(context),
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
            if (candidates.isNotEmpty) ...[
              const Text('Какие аниме вам нравятся?', style: heading),
              for (final r in candidates)
                CheckboxListTile(
                  title: Text(titleOnly(r)),
                  value: liked.contains(r['key']),
                  onChanged: (v) => refresh(() {
                    if (v == true) {
                      liked.add(r['key']);
                    } else {
                      liked.remove(r['key']);
                    }
                  }),
                ),
            ],
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Пропустить'),
            ),
            FilledButton(
              onPressed: () {
                cloud.list(
                  'seeds',
                  <String, Json>{
                    for (final r in [...cloud.rows('seeds'), ...candidates])
                      if (liked.contains(r['key'])) r['key']: r,
                  }.values.toList(),
                );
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
        title: const SparkTitle('Персонально для тебя'),
        subtitle: Text(
          cloud.rows('genres').isEmpty
              ? 'Выбрать любимые жанры'
              : 'Изменить интересы',
        ),
        onTap: chooseGenres,
        trailing: IconButton(
          onPressed: () => setState(() => cycle++),
          icon: AnimatedRotation(
            turns: cycle.toDouble(),
            duration: const Duration(milliseconds: 380),
            child: const Icon(Icons.refresh),
          ),
        ),
      ),
      if (rows.isNotEmpty)
        SizedBox(
          height: 258,
          child: AutoPicks(
            builder: (controller) => ListView.separated(
              controller: controller,
              cacheExtent: 300,
              dragStartBehavior: DragStartBehavior.down,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: rows.length,
              separatorBuilder: (_, i) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final r = rows[i];
                return AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 230),
                  child: SizedBox(
                    key: ValueKey(r['key']),
                    width: 258,
                    child: PosterPress(
                      InkWell(
                        onTap: () => detail(r, heroTag: 'picks-$i-${r["key"]}'),
                        child: Column(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    posterFlight(
                                      context,
                                      tag: 'picks-$i-${r["key"]}',
                                      child: Artwork(r, banner: true),
                                    ),
                                    const DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: Aurora.mist,
                                      ),
                                    ),
                                    Positioned(
                                      top: 8,
                                      left: 8,
                                      child: FrostRating(r['score']),
                                    ),
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: IconButton.filledTonal(
                                        onPressed: () => bookmark(r),
                                        icon: Icon(
                                          has(r) ? Icons.check : Icons.add,
                                        ),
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
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Text(
                              reason(cloud, r),
                              style: secondaryLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              [genresLabel(r), r['year']]
                                  .whereType<String>()
                                  .where((v) => v.isNotEmpty)
                                  .join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: secondaryLabel,
                            ),
                            TextButton.icon(
                              icon: const Icon(
                                Icons.visibility_off_outlined,
                                size: 15,
                              ),
                              label: const Text('Не интересно'),
                              onPressed: () {
                                setState(() => storeRow(cloud, 'ignored', r));
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: const Text(
                                        'Убрано из рекомендаций',
                                      ),
                                      action: SnackBarAction(
                                        label: 'Отменить',
                                        onPressed: () {
                                          if (mounted)
                                            setState(
                                              () => storeRow(
                                                cloud,
                                                'ignored',
                                                r,
                                                remove: true,
                                              ),
                                            );
                                        },
                                      ),
                                    ),
                                  );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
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
  late final cache = ResultsCache(cloud);
  bool denseCatalog = false;
  bool listView = false, hideDone = false, busyMore = false, ended = false;
  String? exclude, format, length, duration, season, rating;
  String studio = '';
  List<Json> extra = [];
  void persistFilters() {
    widget.prefs.setString(
      cloud.key('catalogPrefs'),
      jsonEncode({
        'genre': genre,
        'year': year,
        'score': minimum,
        'sort': sort,
        'high': high,
        'films': films,
        'released': released,
        'ongoing': ongoing,
        'soon': soon,
        'fresh': fresh,
        'list': listView,
        'dense': denseCatalog,
        'hide': hideDone,
        'exclude': exclude,
        'type': format,
        'length': length,
        'duration': duration,
        'studio': studio,
        'season': season,
        'rating': rating,
      }),
    );
  }

  late Future<List<Json>> result = load()..ignore();
  Future<void> more() async {
    if (busyMore || ended || !mounted) return;
    final token = result;
    setState(() => busyMore = true);
    try {
      final rows = await load(page + 1);
      if (!mounted || result != token) return;
      setState(() {
        page++;
        ended = rows.isEmpty;
        extra.addAll(rows);
      });
    } catch (_) {
      if (mounted && result == token)
        feedbackMessage(context, 'Не удалось загрузить страницу');
    } finally {
      if (mounted && result == token) setState(() => busyMore = false);
    }
  }

  bool allowed(Json r, Set<String> done) {
    final n = r['episodeCount'] ?? 0, mins = r['duration'] ?? 0;
    return (!hideDone ||
            (!done.contains(r['key']) &&
                widget.prefs.getInt(cloud.key('done:${r["key"]}')) != 1)) &&
        (exclude == null || !(r['genres'] as List? ?? []).contains(exclude)) &&
        (format == null || r['format'] == format) &&
        (rating == null || r['rating']?.toString().toUpperCase() == rating) &&
        (studio.isEmpty ||
            (r['studios'] ?? [])
                .join(' ')
                .toLowerCase()
                .contains(studio.toLowerCase())) &&
        (length == null ||
            (length == 'До 12 серий'
                ? n > 0 && n <= 12
                : length == '13–26 серий'
                ? n > 12 && n <= 26
                : n > 26)) &&
        (duration == null ||
            (duration == 'До 20 минут'
                ? mins > 0 && mins < 20
                : duration == '20–40 минут'
                ? mins >= 20 && mins <= 40
                : mins > 40));
  }

  Widget dropdown(
    String label,
    List<String> options,
    String? value,
    ValueChanged<String?> set,
  ) => DropdownButton<String>(
    isExpanded: true,
    value: value ?? '',
    items: [
      DropdownMenuItem(value: '', child: Text(label)),
      for (final opt in options)
        DropdownMenuItem(
          value: opt,
          child: Text('$label · $opt', overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) => set(v == '' ? null : v),
  );

  Future<List<Json>> load([int? next]) async {
    final q = query;
    final n = next ?? page;
    final current = source;
    final key = jsonEncode([
      source.name,
      q,
      n,
      genre,
      year,
      minimum,
      sort,
      released,
      soon,
      ongoing,
      films,
      high,
      season,
    ]);
    final starter =
        current == Source.shiki &&
        n == 1 &&
        q.isEmpty &&
        genre == null &&
        year == null &&
        minimum == null &&
        sort == 'popularity' &&
        !released &&
        !soon &&
        !ongoing &&
        !films &&
        !high &&
        season == null;
    final rows = await cache.load(
      starter ? 'catalog39' : key,
      () => fetch(
        current,
        q,
        n,
        genre: genre,
        season: season == null
            ? year
            : '${const {"Зима": "winter", "Весна": "spring", "Лето": "summer", "Осень": "fall"}[season]}_${year ?? DateTime.now().year}',
        minScore: minimum,
        order: q.isEmpty ? sort : "popularity",
        status: released
            ? "released"
            : soon
            ? 'anons'
            : ongoing
            ? 'ongoing'
            : null,
        movies: films,
        rated: high,
      ).timeout(const Duration(seconds: 20)),
      store: starter,
    );
    if (q.isNotEmpty) {
      rankResults(rows, q);
      if (rows.isEmpty &&
          n == 1 &&
          current == Source.shiki &&
          RegExp(r'^[a-zA-Z ]+$').hasMatch(q)) {
        final ru = reverseLatin(q);
        try {
          final alt = await fetch(
            current,
            ru,
            1,
            genre: genre,
            season: year,
            minScore: minimum,
            movies: films,
            rated: high,
          ).timeout(const Duration(seconds: 8));
          rankResults(alt, q);
          rows.addAll(alt);
        } catch (_) {}
      }
    }
    if (rows.isEmpty && q.isNotEmpty && n == 1 && current == Source.shiki) {
      final pool = [
        ...history,
        ...saved,
        ...favorites,
        ...cache.read('popular'),
        ...cache.read('libria'),
        ...cache.read('vost'),
      ];
      return relatedQuery(pool, q)
          .where(
            (r) =>
                (genre == null || (r['genres'] ?? []).contains(genre)) &&
                (year == null || r['year'] == year) &&
                (!high || r['score'] >= 9) &&
                (minimum == null || r['score'] >= minimum!) &&
                (!films || r['format'] == 'MOVIE') &&
                (!ongoing || r['ongoing'] == true) &&
                (!soon || r['statusLabel'] == 'Не вышел') &&
                (!released || r['statusLabel'] == 'Вышел'),
          )
          .toList();
    }
    return rows;
  }

  int revision = 0;
  void reload(int n) => setState(() {
    revision++;
    extra = [];
    busyMore = false;
    ended = false;
    persistFilters();
    page = n;
    query = search.text.trim();
    if (query.isNotEmpty) quest("search");
    result = load()..ignore();
  });
  @override
  void dispose() {
    for (final c in primary) {
      c.dispose();
    }
    inboxRevision.dispose();
    libraryUpdates.dispose();
    lifecycle.dispose();
    cloud.changes.removeListener(restored);
    rotation?.cancel();
    midnight?.cancel();
    barProgress.dispose();
    scroll.dispose();
    carousel.dispose();
    homeBusy.value = false;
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

  Future<List<Json>>? recent;
  int rankKey = 0;
  late final List<List<Json>>? cachedFeed =
      cache.read('libria').isEmpty && cache.read('vost').isEmpty
      ? null
      : [cache.read('libria'), cache.read('vost')];
  late Future<List<List<Json>>> feed = loadFeed();
  Future<List<List<Json>>> loadFeed() async {
    final items = await Future.wait([
      for (final s in [Source.libria, Source.vost])
        cache
            .load(
              s.name,
              () => fetch(
                s,
                '',
                1,
              ).then(verifiedFeed).timeout(const Duration(seconds: 20)),
            )
            .catchError((_) => <Json>[]),
    ]);
    if (items.every((rows) => rows.isEmpty) && cachedFeed != null)
      return cachedFeed!;
    return items;
  }

  void remember(Json item) {
    cloud.number('new:${item["key"]}', 0, send: false);
    cloud.number('hidden:${item["key"]}', 0, send: false);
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
  Future<void> playEvent(Json r) async {
    if (launching) return;
    setState(() => launching = true);
    final release = await resolveRelease(r);
    if (!mounted) return;
    setState(() => launching = false);
    if (ModalRoute.of(context)?.isCurrent != true || ![0, 5].contains(tab))
      return;
    final n = int.tryParse('${r["next"]}');
    final i =
        release?.parts.indexWhere(
          (e) =>
              RegExp(
                r'^(?:Серия\s*)?(\d+)(?:\s+серия)?$',
                caseSensitive: false,
              ).firstMatch(e.name.trim())?.group(1) ==
              '$n',
        ) ??
        -1;
    if (release == null || i < 0) {
      feedbackMessage(
        context,
        'В доступных озвучках эта серия пока не найдена',
      );
      return;
    }
    remember(release.item);
    quest('play');
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Player(release.item, release.parts, initialEpisode: i),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> watch(Json item) async {
    final origin = tab;
    if (launching) return;
    setState(() => launching = true);
    final match = await resolveRelease(item);
    if (!mounted) return;
    setState(() => launching = false);
    if (ModalRoute.of(context)?.isCurrent != true || tab != origin) return;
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
    if (mounted) setState(() {});
  }

  Future<List<Json>> rankedPlays(bool lifetime) async {
    try {
      final List keys = await db
          .rpc('ani_charts', params: {'lifetime': lifetime})
          .timeout(const Duration(seconds: 8));
      final rows = <Json>[];
      for (int i = 0; i < keys.length && mounted; i += 3) {
        final page = await Future.wait(
          keys
              .skip(i)
              .take(3)
              .map(
                (r) => byReleaseKey(
                  r['release_key'],
                ).timeout(const Duration(seconds: 9), onTimeout: () => null),
              ),
        );
        rows.addAll(page.whereType<Json>());
      }
      return verifiedFeed(rows);
    } catch (_) {
      return [];
    }
  }

  Future<List<Json>>? month, allTime;
  void detail(Json item, {String? heroTag}) {
    final time = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280);
    Navigator.push(
      context,
      PageRouteBuilder<void>(
        transitionDuration: time,
        reverseTransitionDuration: time,
        transitionsBuilder: (ctx, a, _, page) => heroTag != null
            ? FrostReveal(a, page, route: true)
            : SizeTransition(sizeFactor: a, axisAlignment: 0, child: page),
        pageBuilder: (_, _, _) => AnimeView(
          item,
          cloud,
          detail,
          (release) {
            if (mounted) {
              remember(release);
              quest('play');
            }
          },
          () => bookmark(item),
          () => love(item),
          () => has(item),
          () => loved(item),
          MediaQuery.disableAnimationsOf(context) ? null : heroTag,
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  Widget poster(Json row) {
    final tag = 'poster-${identityHashCode(row)}-${UniqueKey()}';
    return Poster(
      row,
      has(row),
      () => detail(row, heroTag: tag),
      heroTag: tag,
      onSave: () => bookmark(row),
    );
  }

  Widget grid(
    List<Json> rows, {
    bool paging = false,
    Widget? controls,
  }) => LayoutBuilder(
    builder: (_, c) {
      final columns = controls == null
          ? max(2, (c.maxWidth / 120).floor())
          : max(2, (c.maxWidth / (denseCatalog ? 108 : 162)).floor());
      final tile = (c.maxWidth - 32 - (columns - 1) * 12) / columns;

      return CustomScrollView(
        key: PageStorageKey(
          '$tab/${tab == 1 ? revision : 0}/$source/$query/$libraryTab/$listView/$denseCatalog/$sort/$genre/$year',
        ),
        slivers: [
          if (controls != null) SliverToBoxAdapter(child: controls),
          if (tab == 1 && listView)
            SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (_, i) => Row(
                children: [
                  Expanded(child: animeTile(rows[i], () => detail(rows[i]))),
                  IconButton(
                    onPressed: () => bookmark(rows[i]),
                    icon: Icon(has(rows[i]) ? Icons.check : Icons.add),
                  ),
                ],
              ),
            )
          else if (controls != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 5, 16, 14),
              sliver: SliverFixedExtentList.builder(
                itemExtent:
                    tile * 1.42 +
                    42 +
                    MediaQuery.textScalerOf(
                      context,
                    ).scale(denseCatalog ? 52 : 77),
                itemCount: (rows.length / columns).ceil(),
                itemBuilder: (_, i) => Column(
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final item
                              in rows.skip(i * columns).take(columns)) ...[
                            if (item != rows[i * columns])
                              const SizedBox(width: 12),
                            SizedBox(
                              width: tile,
                              child: CatalogCover(
                                item,
                                saved: has(item),
                                dense: denseCatalog,
                                open: () => detail(
                                  item,
                                  heroTag: 'catalog-${item["key"]}',
                                ),
                                save: () => bookmark(item),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SnowShelf(),
                    const SizedBox(height: 3),
                  ],
                ),
              ),
            )
          else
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
          if (paging && !ended)
            SliverToBoxAdapter(
              child: busyMore
                  ? const LinearProgressIndicator()
                  : TextButton(
                      onPressed: more,
                      child: const Text('Загрузить ещё'),
                    ),
            ),
          SliverToBoxAdapter(
            child: SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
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

  late Future<List<List<Json>>> charts = loadCharts();
  Future<List<List<Json>>> loadCharts() async {
    try {
      final data = await discover().timeout(const Duration(seconds: 12));
      if (data.first.isNotEmpty) {
        widget.prefs.setString(
          cloud.key('cache35.popular'),
          jsonEncode(data.first),
        );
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

  void toggleLight(bool value) {
    if (mounted) setState(() {});
    snowDay.value = value;
    widget.prefs.setBool('snowDay', value);
  }

  Future<void> openMenu() async {
    final name = globeEnabled.value
        ? await showModalBottomSheet<String>(
            context: context,
            backgroundColor: Colors.transparent,
            elevation: 0,
            isScrollControlled: true,
            useSafeArea: true,
            sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
                ? AnimationStyle.noAnimation
                : const AnimationStyle(
                    duration: Duration(milliseconds: 260),
                    reverseDuration: Duration(milliseconds: 250),
                  ),
            builder: (_) => const Globe(),
          )
        : await Navigator.push<String>(
            context,
            MaterialPageRoute(builder: (_) => const MenuList()),
          );
    if (!mounted || name == null) return;
    if (name == 'Обои') {
      select(4);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        profileKey.currentState?.wallpaper();
      });
    } else {
      shortcut(name);
    }
  }

  final profileKey = GlobalKey<HubState>();
  AnimationStyle sheetMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: Duration(milliseconds: 350),
          reverseDuration: Duration(milliseconds: 250),
        );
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
      sheetAnimationStyle: sheetMotion(context),
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .88,
          child: ListView(
            children: [
              const SparkTitle('Настройки'),
              ValueListenableBuilder<bool>(
                valueListenable: globeEnabled,
                builder: (_, v, _) => SwitchListTile(
                  value: v,
                  title: const Text('Вид меню'),
                  subtitle: Text(v ? 'Снежная панель' : 'На весь экран'),
                  secondary: const Icon(Icons.ac_unit),
                  onChanged: (value) {
                    globeEnabled.value = value;
                    widget.prefs.setBool('globe', value);
                  },
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: snowDay,
                builder: (_, v, _) => SwitchListTile(
                  value: v,
                  title: const Text('Белая тема'),
                  secondary: const Icon(Icons.light_mode_outlined),
                  onChanged: toggleLight,
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: saveTraffic,
                builder: (_, value, child) => SwitchListTile(
                  title: const Text('Экономия трафика'),
                  secondary: const Icon(Icons.data_saver_on),
                  value: value,
                  onChanged: (v) {
                    saveTraffic.value = v;
                    widget.prefs.setBool('lowData', v);
                    setState(() {});
                  },
                ),
              ),

              ValueListenableBuilder<bool>(
                valueListenable: snowEnabled,
                builder: (_, value, _) => SwitchListTile(
                  title: const Text('Снег'),
                  secondary: const Icon(Icons.ac_unit),
                  value: value,
                  onChanged: (v) {
                    snowEnabled.value = v;
                    widget.prefs.setBool('snowEnabled', v);
                  },
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: frostMotion,
                builder: (_, value, child) => SwitchListTile(
                  title: const Text('Анимации Frost'),
                  secondary: const Icon(Icons.ac_unit, color: skyBlue),
                  value: value,
                  onChanged: (v) {
                    frostMotion.value = v;
                    widget.prefs.setBool('winterMotion', v);
                  },
                ),
              ),

              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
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
                        Icon(entry.$1, color: accentInk),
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
            randomTitle(pool);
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
          cacheExtent: 288,
          dragStartBehavior: DragStartBehavior.down,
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
                          ? '№ ${i + 1}'
                          : voices
                          ? (genresLabel(item).isEmpty
                                ? item['format']
                                : genresLabel(item))
                          : dates
                          ? (item['premiere'] ?? 'Дата уточняется')
                          : '',
                      style: secondaryLabel.copyWith(color: accentInk),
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
          if (tab == 0) ...[
            IconButton(
              tooltip: 'Сменить тему',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                snowDay.value
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
              ),
              onPressed: () => toggleLight(!snowDay.value),
            ),
            IcePress(
              IconButton(
                tooltip: 'Поиск',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WindowSearch(
                      cloud,
                      charts,
                      detail,
                      () => quest('search'),
                    ),
                  ),
                ),
                icon: const Icon(Icons.search_rounded),
              ),
            ),
            IcePress(
              IconButton(
                tooltip: 'Уведомления',
                onPressed: inbox,
                icon: Badge(
                  isLabelVisible: alerts.isNotEmpty,
                  child: const Icon(Icons.notifications_none_rounded),
                ),
              ),
            ),
            IcePress(
              Builder(
                builder: (c) => IconButton(
                  tooltip: 'Профиль',
                  onPressed: openProfilePanel,
                  icon: member.value['avatar'] == null
                      ? const Icon(Icons.person_outline)
                      : face(member.value['avatar'], 32),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
  void openProfilePanel() {
    final disabled = MediaQuery.disableAnimationsOf(context);
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Закрыть',
      transitionDuration: disabled
          ? Duration.zero
          : const Duration(milliseconds: 260),
      transitionBuilder: (_, animation, secondary, child) {
        final motion = animation.drive(
          CurveTween(curve: Curves.easeInOutCubic),
        );
        return SlideTransition(
          position: Tween(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(motion),
          child: child,
        );
      },
      pageBuilder: (_, a, b) => Align(
        alignment: Alignment.centerRight,
        child: Drawer(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    face(member.value['avatar'], 58),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        member.value['nick'] ?? 'Гость',
                        style: heading,
                      ),
                    ),
                    const CloseButton(),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'В списке · ${saved.length}    История · ${history.length}',
                    style: secondaryLabel,
                  ),
                ),
                const AccountButton(),
                for (final entry in [
                  'Профиль',
                  'Список',
                  'История',
                  'Избранное',
                  'Уведомления',
                  'Настройки',
                  'Друзья',
                  'Квесты',
                ])
                  ListTile(
                    leading: Icon(
                      sections.values
                          .map((g) => g[entry])
                          .whereType<IconData>()
                          .first,
                    ),
                    title: Text(entry),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.pop(context);
                      if (entry == 'Профиль') {
                        select(4);
                      } else if (entry == 'Список') {
                        select(2);
                      } else if (entry == 'История' || entry == 'Избранное') {
                        select(2);
                        setState(() => libraryTab = entry == 'История' ? 2 : 1);
                      } else if (entry == 'Друзья') {
                        pushPage(
                          context,
                          const Talk(title: 'Друзья и подписки'),
                        );
                      } else {
                        chooseMenu(entry);
                      }
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  final barProgress = ValueNotifier(0.0);
  final touches = <int>{};
  final scrolling = <BuildContext>{};
  void syncHome() {
    scrolling.removeWhere((c) => !c.mounted);
    homeBusy.value = tab == 0 && (touches.isNotEmpty || scrolling.isNotEmpty);
  }

  void releaseHome(int pointer) {
    touches.remove(pointer);
    syncHome();
  }

  bool trackHomeScroll(ScrollNotification notice) {
    final source = notice.context;
    if (source != null &&
        (notice is ScrollStartNotification ||
            notice is ScrollEndNotification)) {
      if (notice is ScrollStartNotification) {
        scrolling.add(source);
      } else {
        scrolling.remove(source);
      }
      syncHome();
    }
    if (tab != 0 || notice.depth != 0 || notice.metrics.axis != Axis.vertical)
      return false;
    if (notice.metrics.pixels <= 0) {
      barProgress.value = 0;
    } else if (notice is ScrollUpdateNotification &&
        !notice.metrics.outOfRange) {
      final delta = notice.scrollDelta ?? 0;
      barProgress.value = (barProgress.value + delta / 210).clamp(0.0, 1.0);
    } else if (notice is ScrollEndNotification) {
      barProgress.value = barProgress.value >= .5 ? 1 : 0;
    }
    return false;
  }

  Widget home() => Stack(
    children: [
      Positioned.fill(
        child: FutureBuilder<List<List<Json>>>(
          future: charts,
          builder: (_, snap) {
            final groups = snap.data;
            final popular = groups?.first ?? <Json>[];

            late final picks = personal(
              cloud,
              groups?.take(3).expand((g) => g).toList() ?? [],
              cycle,
            );
            late final pool = <String, Json>{
              for (final list in groups ?? <List<Json>>[])
                for (final r in list) r['key']: r,
            }.values;
            final prior = history.firstOrNull;
            late final like = prior == null
                ? <Json>[]
                : pool
                      .where(
                        (r) =>
                            r['statusLabel'] != 'Не вышел' &&
                            installment(r) == 1 &&
                            !(picks.contains(r) || popular.contains(r)) &&
                            (prior['genres'] as List? ?? []).any(
                              (g) => (r['genres'] as List? ?? []).contains(g),
                            ) &&
                            r['title'] != prior['title'],
                      )
                      .toList();
            late final sequels = pool
                .where((r) => history.any((v) => follows(r, v)))
                .toList();
            late final gems = pool
                .where(
                  (r) =>
                      r['score'] >= 8 &&
                      installment(r) == 1 &&
                      !popular.contains(r) &&
                      !picks.contains(r) &&
                      !like.contains(r) &&
                      r['statusLabel'] != 'Не вышел',
                )
                .toList();
            final blocks = <Widget Function()>[
              () => FutureBuilder<List<List<Json>>>(
                future: feed,
                initialData: cachedFeed,
                builder: (_, releases) {
                  if (!releases.hasData) return const AuroraLoading(520);
                  final top = daily(
                    releases.requireData,
                    popular,
                    releases.connectionState == ConnectionState.done,
                  );
                  banners = top.length;
                  warmNeighbors(
                    top,
                    carousel.hasClients ? positionOf(carousel).round() : 0,
                  );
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
                              (MediaQuery.sizeOf(context).height * .68).clamp(
                                485.0,
                                680.0,
                              ) +
                              max(
                                    0.0,
                                    MediaQuery.textScalerOf(context).scale(26) -
                                        26,
                                  ) *
                                  9,
                          child: Listener(
                            onPointerDown: (_) => rotation?.cancel(),
                            onPointerCancel: (_) => rotate(),
                            onPointerUp: (_) => rotate(),
                            child: PageView.builder(
                              controller: carousel,
                              dragStartBehavior: DragStartBehavior.down,
                              physics: const BannerPhysics(),
                              allowImplicitScrolling: true,
                              onPageChanged: (i) {
                                warmNeighbors(top, i);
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
                                  resume: history.any(
                                    (r) =>
                                        r['key'] == top[i]['key'] &&
                                        widget.prefs.getInt(
                                              cloud.key('done:${r['key']}'),
                                            ) !=
                                            1,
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
                        ),
                        if (top.length > 1) LuxOrbit(carousel, top.length),
                        if (launching) const LinearProgressIndicator(),
                      ],
                    ],
                  );
                },
              ),
              () => ResumeRail(cloud, history, detail, watch),
              () => personalized(picks),
              () => Schedule(
                schedule,
                detail,
                cloud,
                () => select(5),
                play: playEvent,
              ),
              if (popular.isNotEmpty)
                () => showcase('Сейчас популярно', popular, ranked: true),

              () => like.isEmpty
                  ? const SizedBox.shrink()
                  : showcase(
                      'Потому что вы смотрели «${titleOnly(prior!)}»',
                      like,
                      voices: true,
                    ),
              () => Builder(
                builder: (_) => FutureBuilder<List<Json>>(
                  future: recent ??= recentTitles(),
                  builder: (_, s) => s.hasData && s.requireData.isNotEmpty
                      ? showcase('Новинки сезона', s.requireData, dates: true)
                      : const SizedBox.shrink(),
                ),
              ),
              () => sequels.isEmpty
                  ? const SizedBox.shrink()
                  : showcase(
                      'Продолжения любимых аниме',
                      sequels,
                      voices: true,
                    ),
              if (groups != null && groups[3].isNotEmpty)
                () => showcase('Скоро выйдут', groups[3], dates: true),
              () => gems.isEmpty
                  ? const SizedBox.shrink()
                  : showcase('Скрытые жемчужины', gems, voices: true),
              if (groups != null && groups[2].isNotEmpty)
                () => showcase(
                  'Лучшие аниме всех времён',
                  groups[2],
                  ranked: true,
                ),
              () => FutureBuilder<List<List<Json>>>(
                future: feed,
                builder: (_, s) {
                  if (!s.hasData)
                    return const Center(child: LuxPet(walking: true, size: 84));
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
              () => const ListTile(
                title: Text(
                  'Под настроение',
                  style: TextStyle(
                    fontFamily: 'Unbounded',
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              () => SingleChildScrollView(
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
                      Glow(e.key, Icons.ac_unit, false, () {
                        clearFilters();
                        genre = e.value;
                        search.clear();
                        tab = 1;
                        reload(1);
                      }),
                  ],
                ),
              ),
              () => const Padding(
                padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
                child: SparkTitle('Жанры'),
              ),
              () => SingleChildScrollView(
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
                        name == 'Романтика' ? Icons.favorite_border : Icons.tag,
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

              for (final lifetime in [false, true])
                () => Builder(
                  builder: (_) => FutureBuilder<List<Json>>(
                    future: lifetime
                        ? (allTime ??= rankedPlays(true))
                        : (month ??= rankedPlays(false)),
                    builder: (_, snap) {
                      final label = lifetime
                          ? 'Смотрят за всё время'
                          : 'Смотрят в этом месяце';
                      if (snap.hasData && snap.requireData.isNotEmpty)
                        return showcase(label, snap.requireData, voices: true);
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
                              style: secondaryLabel,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              () => ListTile(
                leading: const Icon(Icons.forum),
                title: const Text('Сообщество', style: heading),
                subtitle: const Text('Лента, обсуждения и общий чат'),
                onTap: () => shortcut('Лента'),
              ),
              () => ListTile(
                leading: const Icon(Icons.emoji_events),
                title: const Text('Квесты и достижения', style: heading),
                onTap: () => select(3),
                trailing: IconButton(
                  onPressed: () => shortcut('Достижения'),
                  icon: const Icon(Icons.military_tech),
                ),
              ),
              () => WatchTop(key: ValueKey(rankKey)),
            ];
            return RefreshIndicator(
              onRefresh: () async {
                setState(() {
                  cycle++;
                  schedule = calendar()..ignore();

                  charts = loadCharts();
                  feed = loadFeed();
                  recent = null;
                  rankKey++;
                  month = null;
                  allTime = null;
                });
                if (carousel.hasClients) carousel.jumpToPage(0);
                await charts;
              },
              child: ListView.builder(
                cacheExtent: 120,
                itemCount: blocks.length,
                itemBuilder: (_, i) => blocks[i](),
                controller: scroll,
                key: const PageStorageKey('home'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  bottom: 24 + MediaQuery.paddingOf(context).bottom,
                ),
              ),
            );
          },
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: AnimatedBuilder(
          animation: scroll,
          child: header(),
          builder: (_, child) {
            final t = scroll.hasClients
                ? (scroll.offset / 105).clamp(0.0, 1.0)
                : 0.0;
            return ColoredBox(
              color: Theme.of(
                context,
              ).scaffoldBackgroundColor.withValues(alpha: t * .94),
              child: child,
            );
          },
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
    hideDone = false;
    exclude = format = length = duration = season = rating = null;
    studio = '';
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
      feedbackMessage(
        context,
        'Фильтр по жанрам доступен в основном каталоге.',
      );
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
    sheetAnimationStyle: sheetMotion(context),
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
      final raw = ready
          ? <String, Json>{
              for (final r in [...?snap.data, ...extra]) r['key']: r,
            }.values.toList()
          : <Json>[];
      final done = hideDone
          ? cloud
                .rows('shelves')
                .where((r) => r['state'] == 'Просмотрено')
                .map((r) => r['key'].toString())
                .toSet()
          : <String>{};
      final rows = raw
          .where((r) => allowed(r, done))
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
      if (query.isNotEmpty) {
        rankResults(rows, query);
      } else if (source != Source.shiki) {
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
          query.isEmpty &&
          source == Source.shiki &&
          !ongoing &&
          !soon &&
          sort == 'popularity';
      final controls = Column(
        children: [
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
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 4),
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
                Glow(
                  'Скрыть просмотренные',
                  Icons.visibility_off_outlined,
                  hideDone,
                  () {
                    setState(() {
                      hideDone = !hideDone;
                      persistFilters();
                    });
                  },
                ),
                Glow('Новинки', Icons.bolt, fresh, () => mode(2)),
                Glow('Скоро', Icons.calendar_month, soon, () => mode(3)),
                Glow('Оценка 9+', Icons.star_rounded, high, () {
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
                  child: IcePress(
                    InkWell(
                      onTap: () => genres(raw),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 13,
                        ),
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
                    active: genre != null,
                  ),
                ),
                if (genre != null ||
                    hideDone ||
                    high ||
                    films ||
                    year != null ||
                    minimum != null ||
                    released ||
                    format != null ||
                    studio.isNotEmpty ||
                    season != null ||
                    rating != null ||
                    exclude != null ||
                    length != null ||
                    duration != null)
                  IconButton(
                    tooltip: 'Сбросить фильтры',
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 19),
                    onPressed: () {
                      clearFilters();
                      reload(1);
                    },
                  ),
                const SizedBox(width: 6),
                Flexible(
                  child: IcePress(
                    TextButton.icon(
                      onPressed: sortBy,
                      icon: const Icon(Icons.swap_vert, size: 17),
                      label: Text(
                        query.isNotEmpty ? 'По совпадению' : sorts[sort]!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: accentInk),
                      ),
                    ),
                    active: sort != 'popularity',
                  ),
                ),
              ],
            ),
          ),
          if (ready && rows.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Загружено · ${rows.length}',
                      style: secondaryLabel,
                    ),
                  ),
                  if (!listView)
                    Flexible(
                      child: Text(
                        'Удерживай для обзора',
                        style: secondaryLabel.copyWith(
                          color: accentInk,
                          fontSize: 11,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                ],
              ),
            ),
        ],
      );
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 5),
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        const Flake(22, branch: true),
                        const SizedBox(width: 8),
                        ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (bounds) => LinearGradient(
                            colors: snowDay.value
                                ? const [dayInk, dayAccent]
                                : const [Colors.white, ice],
                          ).createShader(bounds),
                          child: const Text('Каталог', style: heading),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IcePress(
                  IconButton(
                    tooltip: 'Календарь',
                    onPressed: () => select(5),
                    icon: const Icon(Icons.calendar_month),
                  ),
                  active: false,
                ),
                const SizedBox(width: 4),
                IcePress(
                  IconButton(
                    tooltip: 'Случайное из найденного',
                    onPressed: rows.isEmpty ? null : () => randomTitle(rows),
                    icon: const Icon(Icons.shuffle_rounded),
                  ),
                  active: false,
                ),
                const SizedBox(width: 4),
                IcePress(
                  PopupMenuButton<int>(
                    tooltip: 'Вид каталога',
                    initialValue: listView
                        ? 2
                        : denseCatalog
                        ? 1
                        : 0,
                    icon: Icon(
                      listView
                          ? Icons.view_list_rounded
                          : denseCatalog
                          ? Icons.apps_rounded
                          : Icons.grid_view_rounded,
                    ),
                    onSelected: (value) => setState(() {
                      listView = value == 2;
                      denseCatalog = value == 1;
                      persistFilters();
                    }),
                    itemBuilder: (_) => [
                      for (final e in [
                        'Крупные постеры',
                        'Компактная сетка',
                        'Список',
                      ].indexed)
                        PopupMenuItem(value: e.$1, child: Text(e.$2)),
                    ],
                  ),
                  active: listView || denseCatalog,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Expanded(
                  child: IcePress(
                    TextField(
                      controller: search,
                      textAlignVertical: TextAlignVertical.center,
                      textAlign: TextAlign.center,
                      onChanged: (v) {
                        debounce?.cancel();
                        debounce = Timer(const Duration(milliseconds: 520), () {
                          if (mounted && tab == 1) reload(1);
                        });
                      },
                      onSubmitted: (_) => searchNow(),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Название аниме…',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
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
                    active: query.isNotEmpty,
                  ),
                ),
                const SizedBox(width: 4),
                IcePress(
                  IconButton(
                    tooltip: 'Фильтры и история поиска',
                    onPressed: filters,
                    icon: const Icon(Icons.filter_list),
                  ),
                  active:
                      genre != null ||
                      hideDone ||
                      year != null ||
                      minimum != null,
                ),
              ],
            ),
          ),
          if ((rows.isEmpty || !ready) &&
              MediaQuery.viewInsetsOf(context).bottom == 0 &&
              MediaQuery.sizeOf(context).height > 500)
            controls,
          Expanded(
            child: !ready
                ? IceLoading(
                    GridView.builder(
                      padding: const EdgeInsets.all(16),
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: denseCatalog ? 3 : 2,
                        childAspectRatio: .64,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: 8,
                      itemBuilder: (_, i) => DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(17),
                        ),
                      ),
                    ),
                  )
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
                : NotificationListener<ScrollUpdateNotification>(
                    onNotification: (v) {
                      if (pages &&
                          v.metrics.axis == Axis.vertical &&
                          v.metrics.extentAfter < 360 &&
                          v.scrollDelta != null &&
                          v.scrollDelta! > 0)
                        more();
                      return false;
                    },
                    child: grid(rows, paging: pages, controls: controls),
                  ),
          ),
        ],
      );
    },
  );
  Widget viewing() {
    final p = widget.prefs;
    final prefix = cloud.key('watched:');
    final episodes = p
        .getKeys()
        .where((k) => k.startsWith(prefix) && p.getInt(k) == 1)
        .map((k) => k.substring(prefix.length))
        .toList();
    final times = episodes
        .map((e) => p.getInt(cloud.key('runtime:$e')))
        .whereType<int>()
        .where((v) => v > 0)
        .toList();
    final seconds = times.fold<int>(0, (a, b) => a + b);
    final finished = history
        .where((r) => p.getInt(cloud.key('done:${r["key"]}')) == 1)
        .toList();
    final posters = history
        .where(
          (r) =>
              finished.contains(r) ||
              episodes.any((e) => e.startsWith('${r["key"]}:')),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ResumeRail(cloud, history, detail, watch, label: 'Сейчас смотрю'),
        const SizedBox(height: 18),
        const Text('Всего просмотрено', style: heading),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'Завершено аниме в истории · ${finished.length}\nСерий · ${episodes.length}' +
                (times.isEmpty
                    ? ''
                    : '\nДлительность ${times.length} серий · ${seconds ~/ 3600} ч ${seconds ~/ 60 % 60} мин'),
          ),
        ),
        if (posters.isNotEmpty) ...[
          const Text('Что посмотрел', style: heading),
          SizedBox(
            height: 164,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: posters.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 10, 10),
                child: GestureDetector(
                  onTap: () => detail(posters[i]),
                  child: SizedBox(
                    width: 98,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Artwork(posters[i]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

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

  final primary = List.generate(6, (_) => ScrollController());
  void select(int i) {
    touches.clear();
    scrolling.clear();
    homeBusy.value = false;
    if (i == 0) {
      rotate();
    } else {
      rotation?.cancel();
    }
    if (i == tab && i != 0) {
      for (final pos in primary[i].positions) {
        pos.animateTo(
          0,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
      return;
    }
    if (i == tab && i == 0 && scroll.hasClients) {
      scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
      return;
    }
    setState(() {
      tab = i;
      barProgress.value = 0;
      pass = false;
      libraryTab = 0;
      listQuery = '';
    });
  }

  String listQuery = '';
  String? listStatus;
  int listSort = 0;

  static const listStatuses = [
    'Смотрю',
    'Запланировано',
    'Просмотрено',
    'Брошено',
  ];

  int watchedCount(Json row, List<Json> sources) {
    final key = row['key'];
    final id = sid(row);
    var watched = (row['manualWatched'] as int?) ?? 0;
    for (final source in [
      row,
      ...sources.where((r) => id != null && sid(r) == id),
    ]) {
      final k = source['key'] ?? key;
      final last = cloud.p.getInt(cloud.key('last:$k')) ?? 0;
      final done = cloud.p.getInt(cloud.key('done:$k')) == 1;
      final count = cloud.p.getInt(cloud.key('count:$k')) ?? last + 1;
      final progress = done ? count : last;
      if (progress > watched) watched = progress;
    }
    return watched;
  }

  Widget myList() {
    final shelves = cloud.rows('shelves');
    final states = {for (final row in shelves) row['key']: row};
    final base = [
      <String, Json>{
        for (final row in [...saved, ...shelves]) row['key']: row,
      }.values.toList(),
      favorites,
      history,
    ][libraryTab];
    String status(Json row) =>
        shelfStatus(states[row['key']]?['state'] ?? 'Планирую');
    final query = listQuery.trim().toLowerCase();
    final rows = base
        .where(
          (row) =>
              (libraryTab != 0 ||
                  listStatus == null ||
                  status(row) == listStatus) &&
              (query.isEmpty ||
                  [row['title'], row['alt'], ...?(row['aliases'] as List?)]
                      .whereType<String>()
                      .any((name) => name.toLowerCase().contains(query))),
        )
        .toList();
    if (listSort == 1)
      rows.sort(
        (a, b) =>
            titleOnly(a).toLowerCase().compareTo(titleOnly(b).toLowerCase()),
      );
    if (listSort == 2)
      rows.sort(
        (a, b) => (b['score'] as num? ?? 0).compareTo(a['score'] as num? ?? 0),
      );
    return Column(
      children: [
        header(),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final (i, label) in [
                'Список',
                'Избранное',
                'История',
              ].indexed)
                Glow(
                  label,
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
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (value) => setState(() => listQuery = value),
                  textAlignVertical: TextAlignVertical.center,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Поиск в списке',
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              PopupMenuButton<int>(
                tooltip: 'Сортировка',
                icon: const Icon(Icons.sort),
                initialValue: listSort,
                onSelected: (value) => setState(() => listSort = value),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 0, child: Text('По добавлению')),
                  PopupMenuItem(value: 1, child: Text('По названию')),
                  PopupMenuItem(value: 2, child: Text('По рейтингу')),
                ],
              ),
            ],
          ),
        ),
        if (libraryTab == 0)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final label in [
                  'Все',
                  ...listStatuses,
                  if (shelves.any((r) => r['state'] == 'Отложено')) 'Отложено',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: (listStatus ?? 'Все') == label,
                      onSelected: (_) => setState(
                        () => listStatus = label == 'Все' ? null : label,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: rows.isEmpty
              ? Notice(
                  'empty_list',
                  query.isNotEmpty || base.isNotEmpty
                      ? 'Ничего не найдено'
                      : [
                          'Список пока пуст',
                          'В избранном пока пусто',
                          'История пуста',
                        ][libraryTab],
                )
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    6,
                    14,
                    20 + MediaQuery.paddingOf(context).bottom,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SnowShelf(),
                  itemBuilder: (_, i) {
                    final row = rows[i];
                    final entry = states[row['key']];
                    final hero = 'library-$libraryTab-${row["key"]}-$i';
                    final total = int.tryParse('${row["episodeCount"]}') ?? 0;
                    final aired = int.tryParse('${row["aired"]}') ?? 0;
                    final maximum = row['ongoing'] == true && aired > 0
                        ? aired
                        : total;
                    final watched = watchedCount({...row, ...?entry}, history);
                    return PosterPress(
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 5,
                          horizontal: 4,
                        ),
                        onTap: () => detail(row, heroTag: hero),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 36,
                            height: 54,
                            child: posterFlight(
                              context,
                              tag: hero,
                              child: cover(row),
                            ),
                          ),
                        ),
                        title: Text(
                          titleOnly(row),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: libraryTab != 0
                            ? null
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${status(row)} · $watched${total > 0 ? "/$total" : ""} сер.',
                                    style: secondaryLabel,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (total > 0)
                                    LinearProgressIndicator(
                                      value: (watched / total).clamp(0, 1),
                                      color: ice,
                                      minHeight: 2,
                                    ),
                                ],
                              ),
                        trailing: libraryTab != 0
                            ? null
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Изменить статус',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.more_vert),
                                    onPressed: () async {
                                      await pickList(context, cloud, row);
                                      if (mounted) setState(() {});
                                    },
                                  ),
                                  IconButton(
                                    tooltip: 'Отметить ещё одну серию',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Text('+1'),
                                    onPressed:
                                        row['statusLabel'] == 'Не вышел' ||
                                            (maximum > 0 && watched >= maximum)
                                        ? null
                                        : () => setState(() {
                                            storeRow(cloud, 'shelves', {
                                              ...row,
                                              ...?entry,
                                              'manualWatched': watched + 1,
                                              'state':
                                                  total > 0 &&
                                                      watched + 1 >= total
                                                  ? 'Просмотрено'
                                                  : 'Смотрю',
                                            });
                                          }),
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
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: tab == 0,
    onPopInvokedWithResult: (popped, result) {
      if (!popped) select(0);
    },
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: snowDay.value
          ? SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
            )
          : const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
            ),
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: tab != 1,
        body: SafeArea(
          top: false,
          bottom: false,
          child: WinterSky(
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              transitionBuilder: (child, animation) {
                return FrostReveal(animation, child);
              },
              child: PrimaryScrollController(
                controller: primary[tab],
                key: ValueKey(tab),
                child: SafeArea(
                  top: ![0, 1, 2].contains(tab),
                  bottom: false,
                  child: switch (tab) {
                    5 => Schedule(
                      schedule,
                      detail,
                      cloud,
                      () => select(5),
                      play: playEvent,
                      compact: false,
                    ),

                    0 => NotificationListener<ScrollNotification>(
                      onNotification: trackHomeScroll,
                      child: Listener(
                        onPointerDown: (e) {
                          touches.add(e.pointer);
                          syncHome();
                        },
                        onPointerUp: (e) => releaseHome(e.pointer),
                        onPointerCancel: (e) => releaseHome(e.pointer),
                        child: home(),
                      ),
                    ),
                    1 => Column(
                      children: [
                        header(),
                        Expanded(child: catalog()),
                      ],
                    ),
                    2 => myList(),
                    4 => Hub(
                      widget.prefs,
                      chooseMenu,
                      history.firstOrNull,
                      () {
                        if (history.isNotEmpty) detail(history.first);
                      },
                      detail: detail,
                      key: profileKey,
                      viewing: viewing(),
                    ),
                    _ => Quests(widget.prefs, pass, key: ValueKey(pass)),
                  },
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: ValueListenableBuilder<double>(
          valueListenable: barProgress,
          builder: (context, value, bar) => AnimatedSlide(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 250),
            curve: Curves.easeOutQuad,
            offset: Offset(0, tab == 0 ? value * 1.12 : 0),
            child: bar,
          ),
          child: LuxBar(tab, (i) {
            if (i == 4) {
              openMenu();
            } else {
              select(i);
            }
          }),
        ),
      ),
    ),
  );
}

class AutoPicks extends StatefulWidget {
  final Widget Function(ScrollController) builder;
  const AutoPicks({super.key, required this.builder});
  @override
  State<AutoPicks> createState() => _AutoPicks();
}

class _AutoPicks extends State<AutoPicks> {
  final controller = ScrollController();
  Timer? timer;
  void start([bool pause = false]) {
    timer?.cancel();
    timer = Timer(Duration(seconds: pause ? 10 : 5), () {
      start();
      if (homeBusy.value ||
          !controller.hasClients ||
          controller.position.isScrollingNotifier.value ||
          !frostMotion.value ||
          MediaQuery.disableAnimationsOf(context) ||
          ModalRoute.of(context)?.isCurrent != true ||
          !TickerMode.of(context) ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed)
        return;
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final y = box.localToGlobal(Offset.zero).dy;
      if (y + box.size.height <= 0 || y >= MediaQuery.sizeOf(context).height)
        return;
      final max = controller.position.maxScrollExtent;
      if (max > 0)
        controller.animateTo(
          controller.offset >= max - 1 ? 0 : min(max, controller.offset + 270),
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeInOut,
        );
    });
  }

  @override
  void initState() {
    super.initState();
    start();
  }

  @override
  void dispose() {
    timer?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => timer?.cancel(),
    onPointerUp: (_) => start(true),
    onPointerCancel: (_) => start(true),
    child: widget.builder(controller),
  );
}

class BannerPhysics extends ClampingScrollPhysics {
  const BannerPhysics({super.parent});
  @override
  BannerPhysics applyTo(ScrollPhysics? ancestor) =>
      BannerPhysics(parent: buildParent(ancestor));
  @override
  double get minFlingDistance => 8;
  @override
  double get minFlingVelocity => 40;
}
