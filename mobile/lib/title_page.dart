import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'account.dart';
import 'catalog.dart';
import 'design.dart';
import 'member.dart';
import 'player.dart';
import 'talk.dart';

class TitleData {
  final Json item;
  TitleData(this.item);
  late final info = metadata();
  Future<Json> metadata() async {
    final details = await credits(item);
    if (russian(details['info']) == null && russian(item['info']) == null) {
      for (final r in await voices) {
        final desc = russian(r.item['info']);
        if (desc != null) return {...details, 'info': desc};
      }
    }
    return details;
  }

  late final voices = loadVoices();
  Future<List<Release>> loadVoices() async {
    final results = await Future.wait([
      for (final source in [Source.libria, Source.vost])
        findTitle(
          item,
          source,
        ).then((r) => r == null ? null : resolveRelease(r)),
    ]);
    final available = results.whereType<Release>().toList();
    if (available.length == 2 && available.last.item['key'] == item['key'])
      return available.reversed.toList();
    return available;
  }

  Future<Json> stats() async {
    final keys = {
      item['key'],
      for (final r in await voices) r.item['key'],
      if ((await info)['sid'] != null) 'shiki:${(await info)["sid"]}',
    };
    return await db
        .rpc('ani_title_stats', params: {'ids': keys.toList()})
        .timeout(const Duration(seconds: 10));
  }
}

String? frameFor(List<Release> choices, int voice, int i) {
  final parts = choices[voice].parts;
  if (parts[i].still != null) return parts[i].still;
  String? number(Episode p) =>
      RegExp(r'\d+(?:\.\d+)?').firstMatch(p.name)?.group(0);
  for (final other in choices) {
    if (other.parts.length != parts.length ||
        number(parts[i]) == null ||
        number(other.parts[i]) != number(parts[i]))
      continue;
    if (other.parts[i].still != null) return other.parts[i].still;
  }
  return null;
}

String? russian(dynamic raw) {
  if (raw is! String || !RegExp('[А-Яа-яЁё]').hasMatch(raw)) return null;
  return raw
      .replaceAll(RegExp(r'\[[^\]]*\]|<[^>]*>'), '')
      .replaceAll('&quot;', '"')
      .replaceAll('&nbsp;', ' ')
      .trim();
}

class TitlePanel extends StatefulWidget {
  final TitleData data;
  final ValueChanged<Json> onPlay;
  const TitlePanel(this.data, {required this.onPlay, super.key});
  @override
  State<TitlePanel> createState() => _TitlePanel();
}

class _TitlePanel extends State<TitlePanel> {
  int voice = 0, page = 0;
  late var data = widget.data;
  late var stats = data.stats();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FutureBuilder<Json>(
        future: stats,
        builder: (_, s) => Row(
          children: [
            Expanded(
              child: Text(
                '◉  ${s.data?["plays"] ?? "—"} просмотров   ·   ♥  ${s.data?["favorites"] ?? "—"} в избранном',
                style: caption,
              ),
            ),
            IconButton(
              tooltip: 'Обновить статистику AniLux',
              onPressed: () => setState(() => stats = data.stats()),
              icon: const Icon(Icons.refresh, size: 18),
            ),
          ],
        ),
      ),
      FutureBuilder<Json>(
        future: data.info,
        builder: (_, s) {
          final info = s.data ?? {};
          final desc = russian(info['info']) ?? russian(data.item['info']);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SparkTitle('Описание'),
              const SizedBox(height: 8),
              Text(
                desc ??
                    (s.connectionState == ConnectionState.done
                        ? 'Русское описание пока недоступно'
                        : 'Загружаем описание…'),
                style: const TextStyle(height: 1.5, color: Colors.white70),
              ),
              if ((info['studios'] ?? []).isNotEmpty ||
                  (info['people'] ?? []).isNotEmpty) ...[
                const SizedBox(height: 18),
                const SparkTitle('Создатели'),
                const SizedBox(height: 8),
                if ((info['studios'] ?? []).isNotEmpty)
                  Text('Студия · ${info["studios"].join(", ")}'),
                for (final line in info['people'] ?? [])
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      line,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
      const SizedBox(height: 20),
      const SparkTitle('Озвучка и серии'),
      const SizedBox(height: 10),
      FutureBuilder<List<Release>>(
        future: data.voices,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done)
            return const LinearProgressIndicator();
          final choices = snap.data ?? [];
          if (choices.isEmpty)
            return TextButton.icon(
              onPressed: () => setState(() {
                data = TitleData(data.item);
                stats = data.stats();
                voice = page = 0;
              }),
              icon: const Icon(Icons.refresh),
              label: const Text('Серии недоступны · Проверить ещё раз'),
            );
          final release = choices[voice], parts = release.parts;
          Future<void> play(int? i) async {
            widget.onPlay(release.item);
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Player(release.item, parts, initialEpisode: i),
              ),
            );
            if (mounted) setState(() => stats = data.stats());
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final (i, r) in choices.indexed)
                    ChoiceChip(
                      label: Text(r.item['source']),
                      selected: voice == i,
                      selectedColor: const Color(0xff2259ad),
                      onSelected: (_) => setState(() {
                        voice = i;
                        page = 0;
                      }),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: FilledButton.icon(
                  onPressed: () => play(null),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Смотреть с места остановки'),
                ),
              ),
              if (parts.length > 10)
                DropdownButton<int>(
                  value: page,
                  items: [
                    for (int n = 0; n * 10 < parts.length; n++)
                      DropdownMenuItem(
                        value: n,
                        child: Text(
                          'Серии ${n * 10 + 1} – ${((n + 1) * 10).clamp(1, parts.length)}',
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => page = v ?? 0),
                ),
              for (final (i, p) in parts.indexed.skip(page * 10).take(10))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: box(
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 98,
                            height: 56,
                            child: still(frameFor(choices, voice, i), p.name),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            p.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const Icon(
                          Icons.play_circle_fill_rounded,
                          color: Color(0xff81beff),
                        ),
                      ],
                    ),
                    pad: 8,
                    tap: () => play(i),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
  Widget still(String? url, String name) {
    final fallback = ColoredBox(
      color: const Color(0xff142647),
      child: Center(child: Text(name, style: caption)),
    );
    return url == null
        ? fallback
        : CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            placeholder: (_, u) => fallback,
            errorWidget: (_, u, e) => fallback,
          );
  }
}

class Comments extends StatefulWidget {
  final Json item;
  const Comments(this.item, {super.key});
  @override
  State<Comments> createState() => _Comments();
}

class _Comments extends State<Comments> {
  final input = TextEditingController();
  List rows = [];
  bool busy = false;
  String error = '';
  @override
  void initState() {
    super.initState();
    if (member.value['id'] != null) load();
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> load({bool send = false}) async {
    if (busy) return;
    final msg = send ? input.text.trim() : '';
    if (send && msg.isEmpty) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final data = await talk('anime', anime: widget.item['key'], msg: msg);
      if (!mounted) return;
      rows = data['rows'];
      if (send) input.clear();
    } catch (_) {
      error = 'Проверьте подключение и повторите попытку.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 20),
      const SparkTitle('Комментарии'),
      const SizedBox(height: 10),
      if (member.value['id'] == null) ...[
        const Text('Войдите, чтобы читать и оставлять комментарии'),
        const AccountButton(compact: true),
      ] else ...[
        TextField(
          controller: input,
          maxLength: 400,
          maxLines: 3,
          minLines: 1,
          enabled: !busy,
          decoration: InputDecoration(
            hintText: 'Оставить комментарий',
            suffixIcon: IconButton(
              tooltip: 'Опубликовать',
              onPressed: () => load(send: true),
              icon: const Icon(Icons.send_rounded),
            ),
          ),
        ),
        if (busy) const LinearProgressIndicator(),
        if (error.isNotEmpty)
          TextButton(onPressed: load, child: Text(error))
        else if (rows.isEmpty && !busy)
          const Text('Пока нет комментариев', style: caption),
        for (final r in rows.take(3))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(r['nick'] ?? 'Зритель'),
            subtitle: Text(r['body']),
          ),
        OutlinedButton(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Talk(
                  anime: widget.item['key'],
                  title: titleOnly(widget.item),
                ),
              ),
            );
            if (mounted) load();
          },
          child: const Text('Все комментарии и рейтинг'),
        ),
      ],
    ],
  );
}
