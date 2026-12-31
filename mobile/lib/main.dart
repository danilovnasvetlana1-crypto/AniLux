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
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xff080a0f),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xff7bcaff),
          surface: Color(0xff12161f),
        ),
      ),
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
    search.dispose();
    super.dispose();
  }

  bool has(Json item) => saved.any((v) => v['key'] == item['key']);
  void detail(Json item) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item['source'],
                style: TextStyle(color: Theme.of(ctx).colorScheme.primary),
              ),
              Text(item['title'], style: Theme.of(ctx).textTheme.headlineSmall),
              Text(item['meta']),
              const SizedBox(height: 16),
              if (item['info'] != '') Text(item['info']),
              const SizedBox(height: 16),
              if (playable(item)) Episodes(item),
              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    if (has(item)) {
                      saved.removeWhere((v) => v['key'] == item['key']);
                    } else {
                      saved.insert(0, item);
                    }
                  });
                  widget.prefs.setStringList(
                    'saved',
                    saved.map(jsonEncode).toList(),
                  );
                  Navigator.pop(ctx);
                },
                icon: const Icon(Icons.bookmark),
                label: Text(has(item) ? 'Убрать из избранного' : 'В избранное'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget grid(List<Json> items) => GridView.builder(
    key: ValueKey('$source/$tab/$page/$query'),
    padding: const EdgeInsets.all(14),
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 215,
      mainAxisExtent: 308,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
    ),
    itemCount: items.length,
    itemBuilder: (ctx, i) {
      final item = items[i];
      return Material(
        color: const Color(0xff12161f),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => detail(item),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      item['photo'],
                      fit: BoxFit.cover,
                      errorBuilder: (_, e, t) =>
                          const Icon(Icons.movie_outlined, size: 44),
                    ),
                    if (has(item))
                      const Positioned(
                        right: 8,
                        top: 8,
                        child: Icon(
                          Icons.bookmark,
                          color: Colors.lightBlueAccent,
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['title'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item['meta'] == '' ? item['source'] : item['meta'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xff7bcaff),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  Widget catalog() => Column(
    children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            for (final s in Source.values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  showCheckmark: false,
                  label: Text(labels[s.index]),
                  selected: source == s,
                  onSelected: (_) {
                    source = s;
                    reload(1);
                  },
                ),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
        child: TextField(
          controller: search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => reload(1),
          decoration: InputDecoration(
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
            hintText: 'Найти аниме',
            prefixIcon: IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => reload(1),
            ),
            suffixIcon: IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                search.clear();
                reload(1);
              },
            ),
          ),
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Json>>(
          future: result,
          builder: (ctx, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError)
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${labels[source.index]} сейчас недоступен'),
                    TextButton(
                      onPressed: () => reload(page),
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              );
            final items = snap.requireData;
            return Column(
              children: [
                Expanded(
                  child: items.isEmpty
                      ? const Center(child: Text('Ничего не найдено'))
                      : grid(items),
                ),
                if (!(query.isNotEmpty &&
                    (source == Source.libria || source == Source.vost)))
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: page > 1 ? () => reload(page - 1) : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text('Страница $page'),
                      IconButton(
                        onPressed: items.isNotEmpty
                            ? () => reload(page + 1)
                            : null,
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
      title: const Text(
        'AniLux',
        style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xff7bcaff)),
      ),
    ),
    body: tab == 0
        ? catalog()
        : saved.isEmpty
        ? const Center(child: Text('Добавьте аниме из каталога'))
        : grid(saved),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (i) => setState(() => tab = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.grid_view), label: 'Каталог'),
        NavigationDestination(
          icon: Icon(Icons.bookmark_outline),
          label: 'Избранное',
        ),
      ],
    ),
  );
}
