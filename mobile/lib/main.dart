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
  final prefs = await SharedPreferences.getInstance();
  final visits = prefs.getStringList('visits') ?? [];
  if (!visits.contains(today())) {
    await prefs.setStringList('visits', [...visits, today()]);
    await prefs.setInt('coins', (prefs.getInt('coins') ?? 0) + 10);
  }
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AniLux',
      theme: theme,
      home: Home(prefs),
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
  final search = TextEditingController();
  Source source = Source.shiki;
  String query = '';
  int page = 1, tab = 0;
  late final saved = (widget.prefs.getStringList('saved') ?? [])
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
    carousel.dispose();
    search.dispose();
    super.dispose();
  }

  bool has(Json item) => saved.any((v) => v['key'] == item['key']);
  late final history = (widget.prefs.getStringList('history') ?? [])
      .map((s) => jsonDecode(s) as Json)
      .toList();
  late final feed = Future.wait([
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
    widget.prefs.setStringList('history', history.map(jsonEncode).toList());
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
                    p.setInt('score$key', i);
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
              p.setStringList('saved', saved.map(jsonEncode).toList());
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
                            if (p.containsKey('score$key'))
                              box(
                                Text('★ ${p.getInt("score$key")}'),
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
                                tap: () => unavailable(ctx, 'Смотреть вместе'),
                              ),
                            ),
                          ],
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
  Widget home() => FutureBuilder<List<List<Json>>>(
    future: feed,
    builder: (_, snapshot) {
      if (!snapshot.hasData)
        return const Center(child: CircularProgressIndicator());
      final lists = snapshot.requireData;
      final top = lists.expand((v) => v).take(5).toList();
      if (top.isEmpty && history.isEmpty)
        return Notice(
          'error_state',
          'Сервер сейчас не отвечает',
          button: FilledButton(
            onPressed: () => setState(() => tab = 1),
            child: const Text('Открыть каталог'),
          ),
        );
      return ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (top.isNotEmpty)
            SizedBox(
              height: 285,
              child: PageView.builder(
                controller: carousel,
                itemCount: top.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Feature(top[i], open: () => detail(top[i])),
                ),
              ),
            ),
          if (history.isNotEmpty) shelf('Продолжить смотреть', history, 2),
          if (lists[0].isNotEmpty)
            shelf('Новое в каталоге', lists[0], 1, Source.libria),
          if (lists[1].isNotEmpty)
            shelf('Популярное', lists[1], 1, Source.shiki),
          if (lists[2].isNotEmpty)
            shelf('Новые серии', lists[2], 1, Source.vost),
        ],
      );
    },
  );
  final carousel = PageController(viewportFraction: .94);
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
                ongoing = false;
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
      final rows = [
        ...?snap.data,
      ].where((r) => !ongoing || r['ongoing'] == true).toList();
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
                  byScore ? 'По рейтингу' : 'Популярные',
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
  void select(int i) {
    if (i == 4) {
      menu(context, widget.prefs, (name) {
        switch (name) {
          case 'Источники':
            sources();
          case 'История':
          case 'Моя коллекция':
            setState(() {
              tab = 2;
              showHistory = name == 'История';
            });
          case 'Боевой пропуск':
          case 'Ежедневный вход':
          case 'Достижения':
          case 'Уровни':
            setState(() {
              tab = 3;
              pass = name == 'Боевой пропуск' || name == 'Уровни';
            });
          default:
            unavailable(context, name);
        }
      });
      return;
    }
    setState(() {
      tab = i;
      pass = false;
      showHistory = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: tab == 0
        ? AppBar(
            title: Row(
              children: [
                Image.asset('assets/animeon_icon.png', height: 36),
                const SizedBox(width: 9),
                const Text('AniLux'),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () => select(1),
                icon: const Icon(Icons.search),
              ),
            ],
          )
        : null,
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
