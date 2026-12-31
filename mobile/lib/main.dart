import 'design.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'player.dart';
import 'catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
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
  Source source = Source.libria;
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

  void detail(Json item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, refresh) => Scaffold(
            body: ListView(
              padding: EdgeInsets.zero,
              children: [
                Stack(
                  children: [
                    SizedBox(height: 410, child: Feature(item)),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        onPressed: () {
                          setState(() {
                            if (has(item)) {
                              saved.removeWhere(
                                (row) => row['key'] == item['key'],
                              );
                            } else {
                              saved.insert(0, item);
                            }
                          });
                          widget.prefs.setStringList(
                            'saved',
                            saved.map(jsonEncode).toList(),
                          );
                          refresh(() {});
                        },
                        icon: Icon(
                          has(item)
                              ? Icons.bookmark
                              : Icons.bookmark_add_outlined,
                        ),
                        label: Text(has(item) ? 'В избранном' : 'В избранное'),
                      ),
                      if (playable(item)) ...[
                        const SizedBox(height: 24),
                        const Text('Смотреть онлайн', style: heading),
                        Episodes(item, onPlay: () => remember(item)),
                      ],
                      if (item['info'] != '') ...[
                        const SizedBox(height: 22),
                        const Text('Описание', style: heading),
                        const SizedBox(height: 10),
                        Text(
                          item['info'],
                          style: const TextStyle(
                            color: Color(0xffcccada),
                            height: 1.55,
                            fontSize: 15,
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget poster(Json row) => Poster(row, has(row), () => detail(row));
  Widget grid(List<Json> rows) => GridView.builder(
    key: ValueKey('$tab/$source/$page/$query'),
    padding: const EdgeInsets.all(14),
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 175,
      childAspectRatio: .50,
      crossAxisSpacing: 12,
      mainAxisSpacing: 16,
    ),
    itemCount: rows.length,
    itemBuilder: (_, i) => poster(rows[i]),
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
          if (history.isNotEmpty) shelf('Продолжить смотреть', history, 3),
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
  Widget catalog() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: TextField(
          controller: search,
          onSubmitted: (_) => reload(1),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Поиск аниме',
            prefixIcon: IconButton(
              onPressed: () => reload(1),
              icon: const Icon(Icons.search),
            ),
            suffixIcon: IconButton(
              onPressed: () {
                search.clear();
                reload(1);
              },
              icon: const Icon(Icons.close, size: 18),
            ),
          ),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 0),
        child: Row(
          children: [
            for (final s in Source.values)
              Padding(
                padding: const EdgeInsets.only(right: 7),
                child: ChoiceChip(
                  selected: s == source,
                  label: Text(labels[s.index]),
                  showCheckmark: false,
                  selectedColor: purple,
                  labelStyle: const TextStyle(color: Colors.white),
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  onSelected: (_) {
                    source = s;
                    reload(1);
                  },
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Json>>(
          future: result,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError)
              return Notice(
                'error_state',
                '${labels[source.index]} сейчас недоступен',
                button: FilledButton(
                  onPressed: () => reload(page),
                  child: const Text('Повторить'),
                ),
              );
            final rows = snap.requireData;
            return Column(
              children: [
                Expanded(
                  child: rows.isEmpty
                      ? const Notice('empty_search', 'Ничего не найдено')
                      : grid(rows),
                ),
                if (query.isEmpty ||
                    source == Source.list ||
                    source == Source.shiki)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: page > 1 ? () => reload(page - 1) : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text('Страница $page', style: caption),
                      IconButton(
                        onPressed: rows.isEmpty ? null : () => reload(page + 1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: tab == 0
          ? Row(
              children: [
                Image.asset('assets/animeon_icon.png', height: 36),
                const SizedBox(width: 9),
                const Text.rich(
                  TextSpan(
                    text: 'Ani',
                    children: [
                      TextSpan(
                        text: 'Lux',
                        style: TextStyle(color: lilac),
                      ),
                    ],
                  ),
                  style: heading,
                ),
              ],
            )
          : Text(['', 'Каталог', 'Избранное', 'История'][tab]),
      actions: [
        if (tab != 1)
          IconButton(
            onPressed: () => setState(() => tab = 1),
            icon: const Icon(Icons.search_rounded),
          ),
      ],
    ),
    body: switch (tab) {
      0 => home(),
      1 => catalog(),
      2 =>
        saved.isEmpty
            ? const Notice('empty_list', 'В избранном пока пусто')
            : grid(saved),
      _ =>
        history.isEmpty
            ? const Notice('empty_list', 'История пуста')
            : grid(history),
    },
    bottomNavigationBar: BottomNavigationBar(
      currentIndex: tab,
      onTap: (i) => setState(() => tab = i),
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home_rounded),
          label: 'Главная',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.grid_view_outlined),
          activeIcon: Icon(Icons.grid_view_rounded),
          label: 'Каталог',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.bookmark_border_rounded),
          activeIcon: Icon(Icons.bookmark_rounded),
          label: 'Избранное',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.history_rounded),
          label: 'История',
        ),
      ],
    ),
  );
}
