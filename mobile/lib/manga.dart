import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'catalog.dart';
import 'design.dart';
import 'library.dart';
import 'talk.dart';

Future<dynamic> getPublic(Uri url) async {
  final client = HttpClient()
    ..userAgent = 'AniLux/3.2 (Android)'
    ..connectionTimeout = const Duration(seconds: 8);
  try {
    final response = await (await client.getUrl(
      url,
    )).close().timeout(const Duration(seconds: 12));
    if (response.statusCode != 200)
      throw HttpException('HTTP ${response.statusCode}');
    return jsonDecode(
      await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 12)),
    );
  } finally {
    client.close(force: true);
  }
}

String localized(Map? m) => m?['ru'] ?? m?['en'] ?? m?.values.firstOrNull ?? '';
List<Json> parseManga(Json root) {
  final rows = <Json>[];
  for (final r in root['data']) {
    final a = r['attributes'];
    if (a['contentRating'] != 'safe') continue;
    final id = r['id'];
    final image = (r['relationships'] as List)
        .where((v) => v['type'] == 'cover_art')
        .firstOrNull?['attributes']?['fileName'];
    final names = <String, dynamic>{
      ...a['title'],
      for (final n in a['altTitles'] ?? []) ...n,
    };
    rows.add({
      'key': 'md:$id',
      'title': localized(names),
      'photo': image == null
          ? ''
          : 'https://uploads.mangadex.org/covers/$id/$image.512.jpg',
      'info': localized(
        a['description'],
      ).toString().split('---').first.takeText(1500),
      'genres': [
        for (final g in a['tags'] ?? [])
          if (g['attributes']['group'] == 'genre')
            localized(g['attributes']['name']),
      ],
      'year': '${a["year"] ?? ""}',
      'format': switch (a['originalLanguage']) {
        'ko' => 'Манхва',
        'zh' || 'zh-hk' => 'Маньхуа',
        _ => 'Манга',
      },
      'latest': a['latestUploadedChapter'],
    });
  }
  return rows;
}

extension on String {
  String takeText(int n) => length > n ? substring(0, n) : this;
}

Future<List<Json>> mangaList({
  int mode = 0,
  String query = '',
  String? status,
  int offset = 0,
  List<String>? ids,
}) async {
  final params = <String, dynamic>{
    'contentRating[]': 'safe',
    'includes[]': 'cover_art',
    'limit': '24',
    'offset': '$offset',
    'order[${mode == 3 ? "createdAt" : "followedCount"}]': 'desc',
    if (mode == 1) 'originalLanguage[]': 'ko',
    if (mode == 2) 'originalLanguage[]': ['zh', 'zh-hk'],
    if (query.isNotEmpty) 'title': query,
    if (status != null) 'status[]': status,
    if (ids != null) 'ids[]': ids,
  };
  return parseManga(
    await getPublic(Uri.https('api.mangadex.org', '/manga', params)),
  );
}

void storeRow(Library l, String k, Json row, {bool remove = false}) {
  final records = l.rows(k)..removeWhere((v) => v['key'] == row['key']);
  if (!remove) records.insert(0, row);
  l.list(k, records);
}

const mangaStatuses = [
  'Читаю',
  'Прочитано',
  'Планирую прочитать',
  'Отложено',
  'Избранное',
];
const animeStatuses = [
  'Смотрю',
  'Просмотрено',
  'Планирую',
  'Отложено',
  'Брошено',
  'Избранное',
];
Future<void> pickList(
  BuildContext c,
  Library l,
  Json row, {
  bool manga = false,
}) async {
  final labels = manga ? mangaStatuses : animeStatuses;
  final key = manga ? 'books' : 'shelves';
  final old = l.rows(key).where((v) => v['key'] == row['key']).firstOrNull;
  final fav = manga ? 'bookFav' : 'favorites';
  final loved = l.rows(fav).any((v) => v['key'] == row['key']);
  final choice = await showModalBottomSheet<String>(
    context: c,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final label in labels)
            ListTile(
              title: Text(label),
              trailing: (label == labels.last ? loved : old?['state'] == label)
                  ? const Icon(Icons.check, color: ice)
                  : null,
              onTap: () => Navigator.pop(ctx, label),
            ),
          if (old != null)
            ListTile(
              title: const Text('Убрать из категории'),
              onTap: () => Navigator.pop(ctx, ''),
            ),
        ],
      ),
    ),
  );
  if (choice == null) return;
  if (choice == labels.last) {
    storeRow(l, fav, row, remove: loved);
  } else {
    storeRow(l, key, {...row, 'state': choice}, remove: choice.isEmpty);
  }
  l.changes.value++;
}

class MangaHome extends StatefulWidget {
  final Library lib;
  const MangaHome(this.lib, {super.key});
  @override
  State<MangaHome> createState() => _MangaHome();
}

class _MangaHome extends State<MangaHome> {
  int mode = 0, offset = 0;
  String query = '';
  String? status;
  late var data = mangaList();
  void reload([int n = 0]) => setState(() {
    offset = n;
    data = mangaList(mode: mode, query: query, status: status, offset: n);
  });
  Future<void> open(Json row) async {
    await openBook(context, widget.lib, row);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          const SizedBox(width: 16),
          const Expanded(child: Text('Манга', style: heading)),
          IconButton(
            tooltip: 'Моя библиотека',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ShelfPage(widget.lib, true, open),
              ),
            ),
            icon: const Icon(Icons.bookmarks_outlined),
          ),
          IconButton(
            tooltip: 'Открыть свой CBZ',
            onPressed: () => importBook(context, widget.lib),
            icon: const Icon(Icons.file_open_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Статус',
            onSelected: (v) {
              status = v.isEmpty ? null : v;
              reload();
            },
            itemBuilder: (_) => [
              for (final e in {
                '': 'Все',
                'ongoing': 'Выходит',
                'completed': 'Завершено',
                'hiatus': 'Приостановлено',
              }.entries)
                PopupMenuItem(value: e.key, child: Text(e.value)),
            ],
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: TextField(
          decoration: const InputDecoration(
            hintText: 'Поиск манги',
            prefixIcon: Icon(Icons.search),
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: (v) {
            query = v.trim();
            reload();
          },
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            for (final (i, label) in [
              'Популярное',
              'Манхва',
              'Маньхуа',
              'Новинки',
            ].indexed)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(label),
                  selected: i == mode,
                  onSelected: (_) {
                    mode = i;
                    reload();
                  },
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Json>>(
          future: data,
          builder: (_, s) {
            if (s.connectionState != ConnectionState.done)
              return const AuroraLoading(310);
            if (s.hasError)
              return Center(
                child: TextButton(
                  onPressed: () => reload(offset),
                  child: const Text('Каталог MangaDex недоступен · Повторить'),
                ),
              );
            final rows = s.requireData;
            return ListView(
              padding: const EdgeInsets.only(bottom: 18),
              children: [
                if (rows.isNotEmpty)
                  SizedBox(
                    height: 295,
                    child: PageView.builder(
                      itemCount: rows.take(6).length,
                      itemBuilder: (_, i) => InkWell(
                        onTap: () => open(rows[i]),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            cover(rows[i]),
                            const DecoratedBox(
                              decoration: BoxDecoration(gradient: Aurora.mist),
                            ),
                            Positioned(
                              left: 18,
                              right: 18,
                              bottom: 18,
                              child: Text(
                                rows[i]['title'],
                                style: Aurora.title.copyWith(fontSize: 25),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                BookHistory(widget.lib),
                if (rows.isEmpty)
                  const Center(child: Text('Ничего не найдено')),
                for (final row in rows) bookTile(row, () => open(row)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (offset > 0)
                      IconButton(
                        onPressed: () => reload(offset - 24),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    Text('Страница ${offset ~/ 24 + 1}'),
                    if (rows.length == 24)
                      IconButton(
                        onPressed: () => reload(offset + 24),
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
}

Widget bookTile(Json row, VoidCallback tap) => ListTile(
  onTap: tap,
  leading: SizedBox(
    width: 42,
    height: 56,
    child: row['local'] == true ? const Icon(Icons.book) : cover(row),
  ),
  title: Text(row['title'], maxLines: 2, overflow: TextOverflow.ellipsis),
  subtitle: Text(
    [
      row['state'],
      row['format'],
      row['year'],
    ].whereType<String>().where((v) => v.isNotEmpty).join(' · '),
  ),
  trailing: const Icon(Icons.chevron_right),
);

class BookHistory extends StatelessWidget {
  final Library l;
  const BookHistory(this.l, {super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: l.changes,
    builder: (_, v, c) {
      final rows = l.rows('reading');
      if (rows.isEmpty) return const SizedBox.shrink();
      return Column(
        children: [
          const ListTile(title: Text('Продолжить чтение', style: heading)),
          for (final r in rows.take(3))
            bookTile(r, () => openBook(context, l, r)),
        ],
      );
    },
  );
}

Future<void> openBook(BuildContext c, Library l, Json row) async {
  if (row['local'] == true) {
    final f = await localFile(l, row);
    if (!c.mounted) return;
    if (!await f.exists()) {
      if (c.mounted)
        feedbackMessage(c, 'На этом устройстве импортируйте тот же CBZ');
      return;
    }
    if (c.mounted)
      await Navigator.push(
        c,
        MaterialPageRoute(builder: (_) => Reader(l, row, f)),
      );
    return;
  }
  await Navigator.push(c, MaterialPageRoute(builder: (_) => BookPage(l, row)));
}

class BookPage extends StatefulWidget {
  final Library lib;
  final Json row;
  const BookPage(this.lib, this.row, {super.key});
  @override
  State<BookPage> createState() => _BookPage();
}

class _BookPage extends State<BookPage> {
  int offset = 0;
  late var feed = chapters();
  Future<List> chapters() async => (await getPublic(
    Uri.https(
      'api.mangadex.org',
      '/manga/${widget.row["key"].split(":").last}/feed',
      {
        'translatedLanguage[]': ['ru', 'en'],
        'contentRating[]': 'safe',
        'order[chapter]': 'asc',
        'limit': '50',
        'offset': '$offset',
      },
    ),
  ))['data'];
  @override
  Widget build(BuildContext context) {
    final r = widget.row, l = widget.lib;
    final following = l.rows('subscriptions').any((v) => v['key'] == r['key']);
    return Scaffold(
      appBar: AppBar(
        title: Text(r['format']),
        actions: [
          IconButton(
            tooltip: 'Мой список',
            onPressed: () => pickList(context, l, r, manga: true),
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
          IconButton(
            tooltip: 'Новые главы при открытии',
            onPressed: () {
              storeRow(l, 'subscriptions', r, remove: following);
              setState(() {});
            },
            icon: Icon(
              following ? Icons.notifications_active : Icons.notifications_none,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(height: 330, child: cover(r)),
          Text(r['title'], style: heading),
          Text(genresLabel(r), style: caption),
          Text(r['info']),
          FilledButton.icon(
            onPressed: () => importBook(context, l, r),
            icon: const Icon(Icons.file_open),
            label: const Text('Читать свой CBZ'),
          ),
          const Text('Главы · RU / EN', style: heading),
          const Text(
            'Ссылки доступны только для официальных площадок. Для чтения в AniLux импортируйте свой архив.',
            style: caption,
          ),
          FutureBuilder<List>(
            future: feed,
            builder: (_, s) {
              if (s.hasError)
                return TextButton(
                  onPressed: () => setState(() => feed = chapters()),
                  child: const Text('Повторить загрузку глав'),
                );
              if (!s.hasData) return const LinearProgressIndicator();
              final rows = s.requireData;
              return Column(
                children: [
                  if (rows.isEmpty)
                    const Text('Нет доступных глав на этих языках'),
                  for (final chapter in rows)
                    chapterTile(chapter['attributes']),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (offset > 0)
                        TextButton(
                          onPressed: () => setState(() {
                            offset -= 50;
                            feed = chapters();
                          }),
                          child: const Text('Назад'),
                        ),
                      if (rows.length == 50)
                        TextButton(
                          onPressed: () => setState(() {
                            offset += 50;
                            feed = chapters();
                          }),
                          child: const Text('Далее'),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget chapterTile(Json a) {
    final u = Uri.tryParse(a['externalUrl'] ?? '');
    final official =
        u != null &&
        u.scheme == 'https' &&
        [
          'mangaplus.shueisha.co.jp',
          'www.viz.com',
          'www.webtoons.com',
          'comikey.com',
          'www.manga-up.com',
        ].contains(u.host);
    return ListTile(
      title: Text('Глава ${a["chapter"] ?? "—"} · ${a["translatedLanguage"]}'),
      subtitle: Text(a['title'] ?? ''),
      trailing: official ? const Icon(Icons.open_in_new) : null,
      onTap: official
          ? () async {
              if (await launchUrl(u, mode: LaunchMode.externalApplication)) {
                storeRow(widget.lib, 'reading', widget.row);
                widget.lib.changes.value++;
              } else if (mounted) {
                feedbackMessage(context, 'Не удалось открыть главу');
              }
            }
          : null,
    );
  }
}

Future<File> localFile(Library l, Json row) async {
  final hash = sha256.convert(utf8.encode(l.key(row['key']))).toString();
  return File('${(await getApplicationDocumentsDirectory()).path}/$hash.cbz');
}

Future<void> importBook(BuildContext c, Library l, [Json? title]) async {
  try {
    final pick = await FilePicker.platform.pickFiles(type: FileType.any);
    if (pick == null) return;
    final file = pick.files.single;
    if (!RegExp(r'\.(cbz|zip)$', caseSensitive: false).hasMatch(file.name) ||
        file.size > 120 * 1024 * 1024)
      throw const FormatException();
    final src = File(file.path!);
    final hash = await sha256.bind(src.openRead()).first;
    final row = <String, dynamic>{
      ...?title,
      'key': 'cbz:$hash',
      'title': title?['title'] ?? file.name,
      'local': true,
      'format': 'CBZ',
      'photo': '',
    };
    final target = await localFile(l, row);
    await src.copy(target.path);
    if (c.mounted) await openBook(c, l, row);
  } catch (_) {
    if (c.mounted)
      feedbackMessage(c, 'Выберите CBZ или ZIP с изображениями до 120 МБ');
  }
}

List<ArchiveFile> pagesOf(Archive archive) {
  final pages = archive.files
      .where(
        (f) =>
            f.isFile &&
            !f.isSymbolicLink &&
            f.size > 0 &&
            f.size < 24000000 &&
            RegExp(
              r'\.(jpe?g|png|webp)$',
              caseSensitive: false,
            ).hasMatch(f.name) &&
            !f.name.contains('__MACOSX'),
      )
      .toList();
  String sortKey(String s) =>
      s.replaceAllMapped(RegExp(r'\d+'), (m) => m[0]!.padLeft(10, '0'));
  pages.sort((a, b) => sortKey(a.name).compareTo(sortKey(b.name)));
  if (pages.isEmpty || pages.length > 2000) throw const FormatException();
  return pages;
}

class Reader extends StatefulWidget {
  final Library lib;
  final Json row;
  final File file;
  const Reader(this.lib, this.row, this.file, {super.key});
  @override
  State<Reader> createState() => _Reader();
}

class _Reader extends State<Reader> {
  bool full = false, vertical = true;
  late final String k = 'page:${widget.row["key"]}';
  late final Library l = widget.lib;
  late final stream = InputFileStream(widget.file.path);
  late final Future<List<ArchiveFile>> data = load();
  int page = 0;
  PageController? controller;
  ScrollController? sc;
  double extent = 0;
  Future<List<ArchiveFile>> load() async {
    final pages = pagesOf(ZipDecoder().decodeStream(stream));
    page = (l.p.getInt(l.key(k)) ?? 0).clamp(0, pages.length - 1);
    storeRow(l, 'reading', widget.row);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) l.changes.value++;
    });
    return pages;
  }

  void save(int i) {
    if (page == i || !mounted) return;
    page = i;
    l.number(k, i);
  }

  @override
  void dispose() {
    if (full) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    controller?.dispose();
    sc?.dispose();
    stream.close();
    super.dispose();
  }

  void reset() {
    controller?.dispose();
    sc?.dispose();
    controller = null;
    sc = null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    bottomNavigationBar: full
        ? null
        : FutureBuilder<List<ArchiveFile>>(
            future: data,
            builder: (_, s) => !s.hasData
                ? const SizedBox.shrink()
                : SafeArea(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final dir in [-1, 1])
                          TextButton.icon(
                            onPressed: () {
                              final target = (page + dir).clamp(
                                0,
                                s.requireData.length - 1,
                              );
                              if (vertical) {
                                sc?.jumpTo(target * extent);
                              } else {
                                controller?.jumpToPage(target);
                              }
                            },
                            icon: Icon(
                              dir < 0
                                  ? Icons.chevron_left
                                  : Icons.chevron_right,
                            ),
                            label: Text(dir < 0 ? 'Назад' : 'Далее'),
                          ),
                      ],
                    ),
                  ),
          ),
    appBar: full
        ? null
        : AppBar(
            title: Text(widget.row['title']),
            actions: [
              IconButton(
                tooltip: 'В список',
                onPressed: () => pickList(context, l, widget.row, manga: true),
                icon: const Icon(Icons.bookmark_add_outlined),
              ),
              IconButton(
                tooltip: vertical ? 'Постранично' : 'Вертикально',
                onPressed: () => setState(() {
                  vertical = !vertical;
                  reset();
                }),
                icon: Icon(vertical ? Icons.view_carousel : Icons.view_day),
              ),
              IconButton(
                tooltip: 'Во весь экран',
                onPressed: () {
                  SystemChrome.setEnabledSystemUIMode(
                    SystemUiMode.immersiveSticky,
                  );
                  setState(() {
                    full = true;
                    reset();
                  });
                },
                icon: const Icon(Icons.fullscreen),
              ),
            ],
          ),
    body: GestureDetector(
      onTap: full
          ? () {
              SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
              setState(() {
                full = false;
                reset();
              });
            }
          : null,
      child: FutureBuilder<List<ArchiveFile>>(
        future: data,
        builder: (_, s) {
          if (s.hasError)
            return const Center(
              child: Text('В архиве не найдены доступные страницы'),
            );
          if (!s.hasData)
            return const Center(child: CircularProgressIndicator());
          final pages = s.requireData;
          return LayoutBuilder(
            builder: (_, box) {
              extent = box.maxHeight;
              Widget image(BuildContext c, int i) => InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                panEnabled: true,
                child: Center(child: ArchiveImage(pages[i], key: ValueKey(i))),
              );
              if (!vertical)
                return PageView.builder(
                  controller: controller ??= PageController(
                    initialPage: page,
                    keepPage: false,
                  ),
                  itemCount: pages.length,
                  onPageChanged: save,
                  itemBuilder: image,
                );
              sc ??=
                  ScrollController(
                    initialScrollOffset: page * extent,
                    keepScrollOffset: false,
                  )..addListener(() {
                    if (sc != null && sc!.hasClients && extent > 0)
                      save(
                        (sc!.offset / extent).round().clamp(
                          0,
                          pages.length - 1,
                        ),
                      );
                  });
              return ListView.builder(
                controller: sc,
                itemExtent: extent,
                itemCount: pages.length,
                itemBuilder: image,
              );
            },
          );
        },
      ),
    ),
  );
}

class ArchiveImage extends StatefulWidget {
  final ArchiveFile file;
  const ArchiveImage(this.file, {super.key});
  @override
  State<ArchiveImage> createState() => _ArchiveImage();
}

class _ArchiveImage extends State<ArchiveImage> {
  late final bytes = readPage(widget.file);
  @override
  Widget build(BuildContext c) {
    try {
      return Image.memory(
        bytes,
        cacheWidth: 1440,
        fit: BoxFit.contain,
        errorBuilder: (_, e, s) => const Text('Повреждённая страница'),
      );
    } catch (_) {
      return const Text('Ошибка архива');
    }
  }
}

class ShelfPage extends StatefulWidget {
  final Library lib;
  final bool manga;
  final ValueChanged<Json> open;
  const ShelfPage(this.lib, this.manga, this.open, {super.key});
  @override
  State<ShelfPage> createState() => _ShelfPage();
}

class _ShelfPage extends State<ShelfPage> {
  String category = 'Все';
  bool alpha = false;
  @override
  Widget build(BuildContext context) {
    final l = widget.lib, m = widget.manga;
    final labels = m ? mangaStatuses : animeStatuses;
    final fav = l.rows(m ? 'bookFav' : 'favorites'),
        shelf = l.rows(m ? 'books' : 'shelves'),
        history = l.rows(m ? 'reading' : 'history');
    final all = <String, Json>{
      for (final r in [
        ...history,
        if (!m) ...l.rows('saved'),
        ...fav,
        ...shelf,
      ])
        r['key']: r,
    };
    final rows =
        (category == 'Все'
                ? all.values
                : category == 'История'
                ? history
                : category == labels.last
                ? fav
                : shelf.where((r) => r['state'] == category))
            .toList();
    if (alpha) rows.sort((a, b) => a['title'].compareTo(b['title']));
    return Scaffold(
      appBar: AppBar(
        title: Text(m ? 'Моя манга' : 'Мои аниме'),
        actions: [
          IconButton(
            tooltip: 'Сортировать по имени',
            onPressed: () => setState(() => alpha = !alpha),
            icon: Icon(alpha ? Icons.sort_by_alpha : Icons.sort),
          ),
        ],
      ),
      body: Column(
        children: [
          Text(
            'Всего ${all.length} · В избранном ${fav.length} · В истории ${history.length}',
            style: caption,
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final name in ['Все', ...labels, 'История'])
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: ChoiceChip(
                      label: Text(name),
                      selected: category == name,
                      onSelected: (_) => setState(() => category = name),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: rows.isEmpty
                ? const Center(child: Text('Здесь пока нет произведений'))
                : ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final r = rows[i], k = 'score${r["key"]}';
                      return Column(
                        children: [
                          bookTile(r, () => widget.open(r)),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () async {
                                  await pickList(context, l, r, manga: m);
                                  if (mounted) setState(() {});
                                },
                                child: const Text('Категория'),
                              ),
                              PopupMenuButton<int>(
                                onSelected: (v) =>
                                    setState(() => l.number(k, v)),
                                itemBuilder: (_) => [
                                  for (int n = 1; n <= 10; n++)
                                    PopupMenuItem(
                                      value: n,
                                      child: Text('$n / 10'),
                                    ),
                                ],
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Text(
                                    '★ ${l.p.getInt(l.key(k)) ?? "Оценить"}',
                                    style: const TextStyle(color: gold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

Uint8List readPage(ArchiveFile page) {
  final out = _PageBuffer();
  page.writeContent(out);
  return out.getBytes();
}

class _PageBuffer extends OutputMemoryStream {
  void check(int n) {
    if (length + n > 24000000) throw const FormatException();
  }

  @override
  void writeByte(int value) {
    check(1);
    super.writeByte(value);
  }

  @override
  void writeBytes(List<int> bytes, {int? length}) {
    check(length ?? bytes.length);
    super.writeBytes(bytes, length: length);
  }

  @override
  void writeStream(InputStream stream) {
    check(stream.length);
    super.writeStream(stream);
  }
}
