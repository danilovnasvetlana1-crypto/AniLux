import 'package:cached_network_image/cached_network_image.dart';
import 'ice_ui.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'catalog.dart';
import 'design.dart';
import 'library.dart';
import 'search.dart';
import 'shelves.dart';
import 'winter.dart';

String moment(num seconds) {
  final n = seconds.floor();
  return '${n ~/ 60}:${(n % 60).toString().padLeft(2, '0')}';
}

Future<(Json?, String)> identifyFrame(XFile file) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.postUrl(
      Uri.https('api.trace.moe', '/search', {'anilistInfo': ''}),
    );
    request.headers.contentType = ContentType.binary;
    request.add(await file.readAsBytes());
    final response = await request.close().timeout(const Duration(seconds: 25));
    if (response.statusCode == 429)
      return (null, 'Лимит trace.moe исчерпан. Повторите позднее.');
    if (response.statusCode != 200) throw const FormatException();
    final data = jsonDecode(
      await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 10)),
    );
    final match = (data['result'] as List).whereType<Json>().firstOrNull;
    if (match == null ||
        match['anilist'] is! Map ||
        match['anilist']['isAdult'] != false) {
      return (null, 'Подходящего аниме не найдено');
    }
    final info = match['anilist'];
    final similarity = match['similarity'] as num;
    final label = [
      if (match['episode'] != null) 'Серия ${match["episode"]}',
      if (match['from'] is num) moment(match['from']),
      'Сходство ${(similarity * 100).toStringAsFixed(1)}%',
      if (similarity < .9) 'Слабое совпадение',
    ].join('  ·  ');
    final id = info['idMal'];
    if (id is int && id > 0) {
      try {
        final raw = await getPublic(Uri.parse('$shiki/api/animes/$id'));
        final row = parse(Source.shiki, [raw]).firstOrNull;
        if (row == null) return (null, 'Подходящего аниме не найдено');
        if (sid(row) == '$id') return (row, label);
      } catch (_) {}
    }
    return (
      null,
      [
        info['title']?['romaji'] ?? info['title']?['native'],
        label,
      ].whereType<String>().join('\n'),
    );
  } finally {
    client.close(force: true);
  }
}

class WindowSearch extends StatefulWidget {
  final Library cloud;
  final Future<List<List<Json>>> charts;
  final ValueChanged<Json> open;
  final VoidCallback onSearch;
  const WindowSearch(
    this.cloud,
    this.charts,
    this.open,
    this.onSearch, {
    super.key,
  });
  @override
  State<WindowSearch> createState() => _WindowSearch();
}

class _WindowSearch extends State<WindowSearch> {
  final field = TextEditingController();
  Timer? timer;
  int revision = 0;
  bool busy = false;
  String? message, genre;
  List<Json> rows = [];
  @override
  void dispose() {
    timer?.cancel();
    field.dispose();
    super.dispose();
  }

  void reset() {
    timer?.cancel();
    revision++;
    setState(() {
      rows = [];
      genre = null;
      message = null;
      busy = false;
    });
  }

  Future<void> lookup(String value, {String? category}) async {
    reset();
    final current = revision;
    final q = value.trim();
    if (field.text != value)
      field.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    if (q.isEmpty && category == null) return;
    if (q.isNotEmpty) {
      widget.cloud.list('searches', [
        {'key': q},
        ...widget.cloud.rows('searches').where((r) => r['key'] != q).take(14),
      ]);
      widget.onSearch();
    }
    setState(() {
      busy = true;
      genre = category;
    });
    try {
      final result = await fetch(
        Source.shiki,
        q,
        1,
        genre: category,
      ).timeout(const Duration(seconds: 18));
      rankResults(result, q);
      if (result.isEmpty && RegExp(r'^[a-zA-Z ]+$').hasMatch(q)) {
        result.addAll(
          await fetch(
            Source.shiki,
            reverseLatin(q),
            1,
          ).timeout(const Duration(seconds: 10)),
        );
        rankResults(result, q);
      }
      if (!mounted || current != revision) return;
      setState(() {
        busy = false;
        rows = result;
        if (rows.isEmpty)
          message = 'Совпадений нет. Попробуйте другое название.';
      });
    } catch (_) {
      if (mounted && current == revision)
        setState(() {
          busy = false;
          message = 'Поиск недоступен. Повторите запрос.';
        });
    }
  }

  Future<void> voice() async {
    try {
      final text = await const MethodChannel(
        'anilux/speech',
      ).invokeMethod<String>('listen');
      if (mounted && text != null) lookup(text);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Распознавание речи недоступно на устройстве'),
          ),
        );
    }
  }

  Future<void> photo() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Выберите кадр из аниме. Изображение будет отправлено в trace.moe для распознавания.',
                ),
              ),
              for (final option in ImageSource.values)
                ListTile(
                  leading: Icon(
                    option == ImageSource.camera
                        ? Icons.camera_alt_outlined
                        : Icons.photo_outlined,
                  ),
                  title: Text(
                    option == ImageSource.camera ? 'Камера' : 'Галерея',
                  ),
                  onTap: () => Navigator.pop(c, option),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || source == null) return;
    var current = revision;
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (!mounted || file == null) return;
      field.clear();
      reset();
      current = revision;
      setState(() => busy = true);
      final (row, label) = await identifyFrame(
        file,
      ).timeout(const Duration(seconds: 42));
      if (!mounted || current != revision) return;
      setState(() {
        busy = false;
        message = label;
        if (row != null) rows = [row];
      });
    } catch (_) {
      if (mounted && current == revision)
        setState(() {
          busy = false;
          message =
              'Не удалось распознать кадр. Попробуйте другое изображение.';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final recent = widget.cloud.rows('searches');
    final color = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const SparkTitle('Поиск')),
      body: WinterSky(
        SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: accentInk.withValues(alpha: .55)),
                    gradient: LinearGradient(
                      colors: [
                        color.surface.withValues(alpha: .84),
                        accentInk.withValues(alpha: .12),
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: field,
                          textInputAction: TextInputAction.search,
                          decoration: const InputDecoration.collapsed(
                            hintText: 'Название аниме',
                          ),
                          onSubmitted: lookup,
                          onChanged: (s) {
                            reset();
                            if (s.trim().isNotEmpty)
                              timer = Timer(
                                const Duration(milliseconds: 700),
                                () => lookup(s),
                              );
                          },
                        ),
                      ),
                      if (field.text.isNotEmpty ||
                          message != null ||
                          genre != null ||
                          busy)
                        IconButton(
                          tooltip: 'Очистить',
                          onPressed: () {
                            field.clear();
                            reset();
                          },
                          icon: const Icon(Icons.close),
                        ),
                      IconButton(
                        tooltip: 'Голосовой поиск',
                        onPressed: voice,
                        icon: const Icon(Icons.mic_none_rounded),
                      ),
                      IconButton(
                        tooltip: 'Поиск по кадру',
                        onPressed: photo,
                        icon: const Icon(Icons.image_search_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              if (busy) const LinearProgressIndicator(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    if (genre != null) SparkTitle(genre!),
                    if (message != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          message!,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    for (final row in rows)
                      animeTile(row, () => widget.open(row)),
                    if (field.text.isEmpty &&
                        genre == null &&
                        message == null &&
                        !busy) ...[
                      if (recent.isNotEmpty) ...[
                        Row(
                          children: [
                            const Expanded(child: SparkTitle('Недавние')),
                            IconButton(
                              tooltip: 'Очистить историю',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => setState(
                                () => widget.cloud.list('searches', []),
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final r in recent.take(6))
                              ActionChip(
                                label: Text(
                                  r['key'],
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onPressed: () => lookup(r['key']),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 22),
                      FutureBuilder<List<List<Json>>>(
                        future: widget.charts,
                        builder: (_, snap) {
                          final popular = snap.data?.firstOrNull ?? <Json>[];
                          if (popular.isEmpty) return const SizedBox.shrink();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SparkTitle('Сейчас популярно'),
                              SizedBox(
                                height: 158,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: popular.length,
                                  itemBuilder: (_, i) {
                                    final row = popular[i];
                                    return SizedBox(
                                      width: 110,
                                      child: PosterPress(
                                        InkWell(
                                          onTap: () => widget.open(row),
                                          child: Column(
                                            children: [
                                              Container(
                                                margin: const EdgeInsets.all(
                                                  10,
                                                ),
                                                width: 86,
                                                height: 86,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: ice,
                                                    width: 2,
                                                  ),
                                                  boxShadow: const [
                                                    BoxShadow(
                                                      color: Color(0x504dbdff),
                                                      blurRadius: 10,
                                                    ),
                                                  ],
                                                ),
                                                child: ClipOval(
                                                  child: Stack(
                                                    fit: StackFit.expand,
                                                    children: [
                                                      cover(row),
                                                      const DecoratedBox(
                                                        decoration: BoxDecoration(
                                                          gradient: RadialGradient(
                                                            center: Alignment(
                                                              -.48,
                                                              -.65,
                                                            ),
                                                            radius: .74,
                                                            colors: [
                                                              Colors.white70,
                                                              Colors
                                                                  .transparent,
                                                              Color(0x664dbdff),
                                                            ],
                                                            stops: [0, .32, 1],
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  titleOnly(row),
                                                  maxLines: 2,
                                                  textAlign: TextAlign.center,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SparkTitle('Жанры'),
                      for (int n = 0; n < genreIds.length; n += 2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              for (final name in genreIds.keys.skip(n).take(2))
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: SizedBox(
                                      height: 126,
                                      child: Material(
                                        color: const Color(0xff133355),
                                        clipBehavior: Clip.antiAlias,
                                        shape: RoundedRectangleBorder(
                                          side: const BorderSide(
                                            color: Color(0x9986dbff),
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(
                                                18,
                                              ).copyWith(
                                                topRight: const Radius.circular(
                                                  42,
                                                ),
                                              ),
                                        ),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            _GenrePoster(
                                              name,
                                              key: ValueKey(name),
                                            ),
                                            const DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    Color(0x220eaaff),
                                                    Color(0xf003172e),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              left: 10,
                                              right: 8,
                                              bottom: 10,
                                              child: Text(
                                                name,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            Material(
                                              color: Colors.transparent,
                                              child: InkWell(
                                                onTap: () =>
                                                    lookup('', category: name),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (n + 1 == genreIds.length) const Spacer(),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GenrePoster extends StatefulWidget {
  final String name;
  const _GenrePoster(this.name, {super.key});
  @override
  State<_GenrePoster> createState() => _GenrePosterState();
}

class _GenrePosterState extends State<_GenrePoster> {
  static final batches = <int, Future<Json>>{};
  static final chosen = <String, (String, String)>{};
  static Future<Json> load(int start) async {
    final fields = genreIds.values
        .skip(start)
        .take(4)
        .map(
          (id) =>
              'g$id:animes(genre:"$id",order:popularity,limit:20,censored:true){id poster{originalUrl mainUrl}}',
        )
        .join(' ');
    try {
      return await shikiGraph('{$fields}').timeout(const Duration(seconds: 10));
    } catch (_) {
      batches.remove(start);
      return {};
    }
  }

  late Future<(String, String)?> request = choose();
  Future<(String, String)?> choose() async {
    final name = widget.name;
    if (chosen.containsKey(name)) return chosen[name];
    final start = genreIds.keys.toList().indexOf(name) ~/ 4 * 4;
    final data = await batches.putIfAbsent(start, () => load(start));
    final candidates = <String, String>{};
    for (final row in data['g${genreIds[name]}'] ?? []) {
      final url = row['poster']?['originalUrl'] ?? row['poster']?['mainUrl'];
      if (url is String) candidates['${row["id"]}'] = url;
    }
    for (int page = 0; page < 2; page++) {
      if (page == 1) {
        try {
          for (final row in await fetch(Source.shiki, '', 1, genre: name)) {
            final id = sid(row);
            if (id != null && row['photo'] is String)
              candidates[id] = row['photo'];
          }
        } catch (_) {}
      }
      for (final e in candidates.entries) {
        if (!mounted) return null;
        if (!e.value.startsWith('https://') ||
            failed.contains(e.value) ||
            chosen.values.any((v) => v.$1 == e.key || v.$2 == e.value))
          continue;
        return chosen[name] = (e.key, e.value);
      }
    }
    return null;
  }

  final failed = <String>{};
  @override
  Widget build(BuildContext context) {
    const loading = IceLoading(ColoredBox(color: Color(0xff21476a)));
    return FutureBuilder<(String, String)?>(
      future: request,
      builder: (_, snap) {
        if (snap.connectionState != ConnectionState.done) return loading;
        final pair = snap.data;
        if (pair == null)
          return const Center(child: Icon(Icons.ac_unit, size: 44, color: ice));
        return Image(
          image: ResizeImage(CachedNetworkImageProvider(pair.$2), width: 480),
          fit: BoxFit.cover,
          alignment: const Alignment(0, -.45),
          frameBuilder: (_, child, frame, _) => frame == null ? loading : child,
          errorBuilder: (_, _, _) {
            if (failed.add(pair.$2)) {
              chosen.remove(widget.name);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => request = choose());
              });
            }
            return loading;
          },
        );
      },
    );
  }
}
