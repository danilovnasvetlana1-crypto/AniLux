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
      debugShowCheckedModeBanner: false,
      title: 'AniLux',
      theme: theme,
      home: ValueListenableBuilder(
        valueListenable: member,
        builder: (context, m, _) {
          if (m.isEmpty && db.auth.currentUser != null)
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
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
          for (final r in alerts)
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
            'Проверяем до 12 сохранённых тайтлов AniLibria и AnimeVost при открытии приложения.',
            style: caption,
          ),
          ListTile(
            leading: const Icon(Icons.system_update),
            title: Text(
              buildNumber > 8
                  ? 'В репозитории новая версия'
                  : 'AniLux 2.5.0 · Сборки GitHub',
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
  final search = TextEditingController();
  Source source = Source.shiki;
  String query = '';
  int page = 1, tab = 0;
  late final saved = (widget.prefs.getStringList(cloud.key('saved')) ?? [])
      .map((v) => jsonDecode(v) as Json)
      .toList();
  late Future<List<Json>> result = load();
  Future<List<Json>> load() =>
      fetch(source, query, page).timeout(const Duration(seconds: 20));
  void reload(int n) => setState(() {
    page = n;
    query = search.text.trim();
    if (query.isNotEmpty) quest("search");
    result = load();
  });
  @override
  void dispose() {
    lifecycle.dispose();
    cloud.changes.removeListener(restored);
    carousel.dispose();
    search.dispose();
    super.dispose();
  }

  bool has(Json item) => saved.any((v) => v['key'] == item['key']);
  late final history = (widget.prefs.getStringList(cloud.key('history')) ?? [])
      .map((s) => jsonDecode(s) as Json)
      .toList();
  late Future<List<List<Json>>> feed = loadFeed();
  Future<List<List<Json>>> loadFeed() => Future.wait([
    for (final s in [Source.libria, Source.shiki, Source.vost])
      fetch(
        s,
        '',
        1,
      ).timeout(const Duration(seconds: 20)).catchError((_) => <Json>[]),
  ]);
  void remember(Json item) {
    setState(() {
      history.removeWhere((row) => row['key'] == item['key']);
      history.insert(0, item);
      if (history.length > 80) history.removeLast();
    });
    cloud.list('history', history);
  }

  bool pass = false, ongoing = false, byScore = false, showHistory = false;
  void quest(String key) {
    final p = widget.prefs;
    if (p.getString(key) == today()) return;
    p.setString(key, today());
    p.setInt('xp', (p.getInt('xp') ?? 0) + 10);
  }

  void detail(Json item) {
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
                            cover(item),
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
                                '${item["ongoing"] == true ? "🟢 ОНГОИНГ   ·   " : ""}${item["source"]}'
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
                        if (playable(item))
                          Episodes(
                            item,
                            onPlay: () {
                              remember(item);
                              quest('play');
                            },
                          )
                        else
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              source = Source.libria;
                              tab = 1;
                              search.text = item['title'];
                              reload(1);
                            },
                            icon: const Icon(Icons.search),
                            label: const Text('Найти озвучку'),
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
                        if (cloud.id != null)
                          OutlinedButton.icon(
                            onPressed: () => pushPage(
                              ctx,
                              Talk(anime: key, title: item['title']),
                            ),
                            icon: const Icon(Icons.forum_outlined),
                            label: const Text('Отзывы и рейтинг зрителей'),
                          ),
                        if (item['info'] != '') ...[
                          const SizedBox(height: 22),
                          const Text('Описание', style: heading),
                          const SizedBox(height: 10),
                          Text(
                            item['info'],
                            style: const TextStyle(
                              color: Colors.white70,
                              height: 1.55,
                            ),
                          ),
                        ],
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

  Widget poster(Json row) => Poster(row, has(row), () => detail(row));

  Widget grid(List<Json> rows, {bool paging = false}) => LayoutBuilder(
    builder: (_, c) {
      final columns = max(3, (c.maxWidth / 145).floor());
      final width = (c.maxWidth - 32 - (columns - 1) * 10) / columns;
      return CustomScrollView(
        key: ValueKey('$tab/$source/$page/$query/$showHistory'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 10,
                mainAxisSpacing: 18,
                mainAxisExtent: width * 1.5 + 60,
              ),
              itemCount: rows.length,
              itemBuilder: (_, i) => poster(rows[i]),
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
                Expanded(child: Text(title, style: heading)),
                IconButton(
                  onPressed: () => setState(() {
                    tab = target;
                    showHistory = target == 2;
                    if (next != null) {
                      source = next;
                      ongoing = title == 'Онгоинги';
                      high = films = byScore = false;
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
  int slide = 0;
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
    cloud.list('saved', saved);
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
                child: AspectRatio(aspectRatio: .65, child: poster(saved[i])),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget section(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 26, 16, 0),
    child: Text(
      title,
      style: caption.copyWith(fontSize: 10, letterSpacing: 1.6),
    ),
  );
  Widget home() => FutureBuilder<List<List<Json>>>(
    future: feed,
    builder: (_, snapshot) {
      final lists = snapshot.data ?? [<Json>[], <Json>[], <Json>[]];
      final top = lists.expand((r) => r).take(6).toList();
      final picks = recommend(lists.expand((v) => v).toList(), [
        ...saved,
        ...history,
      ]);
      final active = lists[0].where((r) => r['ongoing'] == true).toList();
      return Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async {
              setState(() => feed = loadFeed());
              await feed;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              key: const PageStorageKey('home'),
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                if (top.isNotEmpty) ...[
                  SizedBox(
                    height: (MediaQuery.sizeOf(context).height * .74).clamp(
                      440.0,
                      670.0,
                    ),
                    child: PageView.builder(
                      controller: carousel,
                      onPageChanged: (i) => setState(() => slide = i),
                      itemCount: top.length,
                      itemBuilder: (_, i) => Feature(
                        top[i],
                        open: () => detail(top[i]),
                        saved: has(top[i]),
                        save: () => bookmark(top[i]),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (int i = 0; i < top.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 12,
                          ),
                          width: i == slide ? 19 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: i == slide ? purple : Colors.white24,
                          ),
                        ),
                    ],
                  ),
                ] else
                  SizedBox(
                    height: 385,
                    child: snapshot.hasData
                        ? Notice(
                            'error_state',
                            'Не удалось загрузить ленту',
                            button: TextButton(
                              onPressed: () =>
                                  setState(() => feed = loadFeed()),
                              child: const Text('Обновить'),
                            ),
                          )
                        : const Center(child: CircularProgressIndicator()),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: box(
                    Stack(
                      children: [
                        Positioned(
                          right: -8,
                          top: 0,
                          child: Image.asset(
                            'assets/mascot-trophy.png',
                            width: 135,
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '✧  КВЕСТЫ',
                              style: caption.copyWith(
                                color: lilac,
                                letterSpacing: 2,
                              ),
                            ),
                            const SizedBox(height: 25),
                            Text(
                              'Задания\nдня',
                              style: heading.copyWith(fontSize: 27),
                            ),
                            const SizedBox(height: 25),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () => select(3),
                                child: const Text('Перейти к квестам  →'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    color: const Color(0xff1b1233),
                    pad: 17,
                    radius: 20,
                  ),
                ),
                section('●  НА ЧЁМ ОСТАНОВИЛИСЬ'),
                if (picks.isNotEmpty) shelf('По вашим жанрам', picks, 1),
                if (history.isNotEmpty)
                  shelf('Продолжить просмотр', history, 2)
                else
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Продолжить просмотр', style: heading),
                        const SizedBox(height: 12),
                        box(
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.play_arrow_outlined),
                            title: const Text('Начните смотреть'),
                            subtitle: const Text(
                              'Прогресс сохранится на устройстве',
                              style: caption,
                            ),
                            onTap: () => select(1),
                            trailing: const Icon(Icons.chevron_right),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: box(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '✧  Новое на AniLux',
                          style: caption.copyWith(color: lilac),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Моя коллекция',
                          style: heading.copyWith(fontSize: 23),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Добавляйте тайтлы в список и листайте свою коллекцию.',
                        ),
                        const SizedBox(height: 15),
                        FilledButton(
                          onPressed: collection,
                          child: Text(
                            saved.isEmpty
                                ? 'Найти тайтлы  →'
                                : 'Открыть коллекцию  →',
                          ),
                        ),
                        if (top.length >= 3)
                          SizedBox(
                            height: 142,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (int i = 0; i < 3; i++)
                                  Transform.rotate(
                                    angle: (i - 1) * .14,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(9),
                                      child: SizedBox(
                                        width: 72,
                                        height: i == 1 ? 120 : 100,
                                        child: cover(top[i]),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    pad: 16,
                  ),
                ),
                section('БЫСТРЫЙ ДОСТУП'),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Разделы', style: heading),
                      const SizedBox(height: 10),
                      box(
                        Column(
                          children: [
                            for (final group in [
                              [
                                (Icons.explore_outlined, 'Каталог', 1),
                                (Icons.event_available, 'Календарь', 3),
                                (
                                  Icons.collections_bookmark_outlined,
                                  'Подборки',
                                  2,
                                ),
                              ],
                              [
                                (Icons.history, 'История', 5),
                                (Icons.bookmarks_outlined, 'Коллекция', 6),
                                (Icons.menu, 'Меню', 4),
                              ],
                            ])
                              Row(
                                children: [
                                  for (final entry in group)
                                    Expanded(
                                      child: InkWell(
                                        onTap: () {
                                          if (entry.$3 == 6) {
                                            collection();
                                          } else if (entry.$3 == 5) {
                                            setState(() {
                                              tab = 2;
                                              showHistory = true;
                                            });
                                          } else {
                                            select(entry.$3);
                                          }
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 15,
                                          ),
                                          child: Column(
                                            children: [
                                              Icon(entry.$1),
                                              const SizedBox(height: 6),
                                              Text(
                                                entry.$2,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                        pad: 4,
                      ),
                    ],
                  ),
                ),
                if (active.isNotEmpty) ...[
                  section('ВЫХОДЯТ СЕЙЧАС'),
                  shelf('Онгоинги', active, 1, Source.libria),
                ],
                if (lists[0].isNotEmpty)
                  shelf('Новые серии', lists[0], 1, Source.libria),
                if (lists[1].isNotEmpty) ...[
                  shelf('Популярное', lists[1], 1, Source.shiki),
                  section('ЧАРТ  ·  SHIKIMORI'),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Рейтинг аниме', style: heading),
                        const SizedBox(height: 12),
                        Ranking(lists[1], detail),
                      ],
                    ),
                  ),
                ],
                if (lists[2].isNotEmpty)
                  shelf('Новое на AnimeVost', lists[2], 1, Source.vost),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black87, Colors.transparent],
              ),
            ),
            child: Row(
              children: [
                Image.asset('assets/animeon_icon.png', width: 24),
                const SizedBox(width: 7),
                const Text.rich(
                  TextSpan(
                    text: 'Ani',
                    children: [
                      TextSpan(
                        text: 'Lux',
                        style: TextStyle(color: purple),
                      ),
                    ],
                  ),
                  style: heading,
                ),
                const Spacer(),
                IconButton(
                  onPressed: inbox,
                  icon: Badge(
                    isLabelVisible: alerts.isNotEmpty || buildNumber > 8,
                    child: const Icon(Icons.notifications_none),
                  ),
                ),
                box(
                  const Icon(Icons.search, size: 21),
                  pad: 9,
                  radius: 28,
                  tap: () => select(1),
                ),
                const SizedBox(width: 8),
                const AccountButton(compact: true),
              ],
            ),
          ),
        ],
      );
    },
  );
  void sources() => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Источник каталога', style: heading),
          for (final s in Source.values)
            ListTile(
              title: Text(labels[s.index]),
              trailing: source == s
                  ? const Icon(Icons.check, color: purple)
                  : null,
              onTap: () {
                Navigator.pop(c);
                source = s;
                ongoing = films = high = byScore = fresh = false;
                reload(1);
              },
            ),
        ],
      ),
    ),
  );
  Widget catalog() => FutureBuilder<List<Json>>(
    future: result,
    builder: (_, snap) {
      final rows = [...?snap.data]
          .where(
            (r) =>
                (!ongoing || r['ongoing'] == true) &&
                (!high || r['score'] >= 9) &&
                (!films ||
                    ['MOVIE', 'ФИЛЬМ', 'ПОЛНОМЕТРАЖНЫЙ'].contains(r['format'])),
          )
          .toList();
      if (byScore)
        rows.sort((a, b) => (b['score'] as num).compareTo(a['score']));
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                const Text(
                  'Каталог',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 21),
                ),
                const SizedBox(width: 9),
                box(Text('${rows.length}', style: caption), pad: 5),
                const Spacer(),
                IconButton(
                  onPressed: rows.isEmpty
                      ? null
                      : () => detail(rows[Random().nextInt(rows.length)]),
                  icon: const Icon(Icons.shuffle, size: 20),
                ),
                box(
                  const Icon(Icons.tune, size: 19),
                  pad: 9,
                  radius: 24,
                  tap: sources,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: search,
              onSubmitted: (_) => reload(1),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Найти аниме',
                contentPadding: EdgeInsets.zero,
                prefixIcon: IconButton(
                  onPressed: () => reload(1),
                  icon: const Icon(Icons.search),
                ),
                suffixIcon: query.isEmpty
                    ? null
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 9),
            child: Row(
              children: [
                pill(
                  byScore
                      ? 'По рейтингу'
                      : fresh
                      ? 'По обновлению'
                      : 'Популярные',
                  icon: Icons.swap_vert,
                  tap: () => setState(() => byScore = !byScore),
                ),
                const SizedBox(width: 16),
                pill(
                  'Сейчас выходит',
                  icon: Icons.play_circle_outline,
                  active: ongoing,
                  tap: () => setState(() => ongoing = !ongoing),
                ),
                const SizedBox(width: 8),
                pill(
                  'Новые серии',
                  icon: Icons.bolt_outlined,
                  active: fresh,
                  tap: () {
                    fresh = !fresh;
                    source = fresh ? Source.libria : Source.shiki;
                    byScore = ongoing = films = high = false;
                    reload(1);
                  },
                ),
                const SizedBox(width: 8),
                pill(
                  'Оценка 9+',
                  icon: Icons.star_rounded,
                  active: high,
                  tap: () => setState(() => high = !high),
                ),
                const SizedBox(width: 8),
                pill(
                  'Фильмы',
                  icon: Icons.movie_outlined,
                  active: films,
                  tap: () => setState(() => films = !films),
                ),
                const SizedBox(width: 8),
                pill(
                  labels[source.index],
                  icon: Icons.bolt_outlined,
                  tap: sources,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white10),
          Expanded(
            child: snap.connectionState != ConnectionState.done
                ? const Center(child: CircularProgressIndicator())
                : snap.hasError
                ? Notice(
                    'error_state',
                    '${labels[source.index]} сейчас недоступен',
                    button: FilledButton(
                      onPressed: () => reload(page),
                      child: const Text('Повторить'),
                    ),
                  )
                : rows.isEmpty
                ? const Notice('empty_search', 'Ничего не найдено')
                : grid(
                    rows,
                    paging:
                        query.isEmpty ||
                        source == Source.list ||
                        source == Source.shiki,
                  ),
          ),
          if (rows.isEmpty && page > 1)
            TextButton(
              onPressed: () => reload(page - 1),
              child: const Text('Назад'),
            ),
        ],
      );
    },
  );
  void chooseMenu(String name) {
    switch (name) {
      case 'Источники':
        sources();
      case 'История':
      case 'Моя коллекция':
        setState(() {
          tab = 2;
          showHistory = name == 'История';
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
      showHistory = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: switch (tab) {
        0 => home(),
        1 => catalog(),
        2 => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  pill(
                    'Список',
                    active: !showHistory,
                    tap: () => setState(() => showHistory = false),
                  ),
                  const SizedBox(width: 10),
                  pill(
                    'История',
                    active: showHistory,
                    tap: () => setState(() => showHistory = true),
                  ),
                ],
              ),
            ),
            Expanded(
              child: showHistory
                  ? (history.isEmpty
                        ? const Notice('empty_list', 'История пуста')
                        : grid(history))
                  : (saved.isEmpty
                        ? const Notice('empty_list', 'Список пуст')
                        : grid(saved)),
            ),
          ],
        ),
        4 => Hub(widget.prefs, chooseMenu, history.firstOrNull, () {
          if (history.isNotEmpty) detail(history.first);
        }),
        _ => Quests(widget.prefs, pass, key: ValueKey(pass)),
      },
    ),
    bottomNavigationBar: BottomNavigationBar(
      currentIndex: tab,
      onTap: select,
      selectedFontSize: 11,
      unselectedFontSize: 11,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          label: 'Главная',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.explore_outlined),
          label: 'Каталог',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.playlist_play),
          label: 'Список',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.emoji_events_outlined),
          label: 'Квесты',
        ),
        BottomNavigationBarItem(icon: Icon(Icons.menu), label: 'Меню'),
      ],
    ),
  );
}
