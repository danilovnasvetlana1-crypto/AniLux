part of 'work.dart';

int airDate(Json a) {
  final date = a['airedOn'];
  final year = int.tryParse('${date?["year"] ?? a["year"]}') ?? 9999;
  return year * 10000 +
      (date?['month'] as int? ?? 1) * 100 +
      (date?['day'] as int? ?? 1);
}

List<Json> titleCast(List source) {
  final rows = <String, Json>{};
  for (final row in [...leadCast(source), ...source.whereType<Json>()]) {
    final id = row['character']?['id'];
    if (id != null) rows.putIfAbsent('$id', () => row);
  }
  return rows.values.toList();
}

String personName(Json p) =>
    [
      p['russian'],
      p['name'],
    ].whereType<String>().where((s) => s.trim().isNotEmpty).firstOrNull ??
    '';
Widget section(String name, {Widget? end}) => Padding(
  padding: const EdgeInsets.only(top: 24, bottom: 12),
  child: Row(
    children: [
      Expanded(
        child: Text(
          name,
          style: heading.copyWith(fontSize: 19, letterSpacing: -.4),
        ),
      ),
      if (end != null) end,
    ],
  ),
);

class _Bones extends StatelessWidget {
  const _Bones();
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final width in [1.0, .87, .62])
        Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: width,
            child: Container(
              height: 13,
              margin: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
    ],
  );
}

extension _Cinema on _AnimeView {
  Widget overview() => FutureBuilder<Json>(
    future: data.info,
    builder: (context, s) {
      final d = s.data ?? <String, dynamic>{};
      final frames = (d['screenshots'] as List? ?? [])
          .where((e) => e['originalUrl'] != null || e['x332Url'] != null)
          .toList();
      final status = {
        for (final v in d['statusesStats'] ?? []) v['status']: v['count'],
      };

      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heroPanel(d, frames),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    releases(false, d),
                    actions(),
                    if (s.connectionState != ConnectionState.done)
                      const _Bones()
                    else
                      description(d),
                    seasons(d),
                    releases(true, d),
                    if (frames.isNotEmpty) Gallery(frames),
                    if (status.isNotEmpty) Audience(status, const []),
                    localStats(false),
                    localStats(true),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: rate,
                        icon: const Icon(Icons.star_rounded, color: gold),
                        label: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Text(
                            score == null
                                ? 'Поставить оценку'
                                : 'Моя оценка · $score / 10  ›',
                            key: ValueKey(score),
                          ),
                        ),
                      ),
                    ),
                    castPreview(),
                    crew(d),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  Widget heroPanel(Json d, List frames) {
    final title = personName(d).isEmpty
        ? titleOnly(r)
        : d['russian'] ?? titleOnly(r);
    final original = d['japanese'] ?? d['name'] ?? r['alt'];
    final alt = original is List ? original.join(' ') : original;
    final episodes = d['episodes'] ?? r['episodeCount'];
    final status =
        const {
          'ongoing': 'Выходит',
          'anons': 'Анонс',
          'released': 'Завершено',
        }[d['status']] ??
        r['statusLabel'];
    final img = Artwork(r, banner: true);
    final coverImage = widget.hero == null
        ? img
        : Hero(tag: widget.hero!, child: img);
    final wide = MediaQuery.sizeOf(context).width;
    final w = (wide * .26).clamp(78.0, 126.0).toDouble();
    final h = (wide * .54).clamp(164.0, 300.0).toDouble();
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: h + 60,
          child: frames.isNotEmpty && !saveTraffic.value
              ? shot(
                  frames.first['originalUrl'] ?? frames.first['x332Url'],
                  width: 1080,
                )
              : coverImage,
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: h + 61,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black12, bg.withValues(alpha: .65), bg],
                stops: const [0, .55, 1],
              ),
            ),
          ),
        ),
        Positioned.fill(child: PosterLight(r)),
        Padding(
          padding: EdgeInsets.fromLTRB(18, h * .66, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    width: w,
                    height: w * 1.48,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(17),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black54,
                          blurRadius: 20,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: cover(r),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FutureBuilder<Json>(
                          future: stats,
                          builder: (_, snap) {
                            final average = snap.data?['average'];
                            return average == null
                                ? const SizedBox.shrink()
                                : Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: FrostRating('AniLux · $average'),
                                  );
                          },
                        ),
                        Text(
                          title,
                          style: heading.copyWith(
                            fontSize: wide < 360 ? 20 : 24,
                            height: 1.12,
                            letterSpacing: -.6,
                            shadows: const [Shadow(blurRadius: 8)],
                          ),
                        ),
                        if (alt != null && alt != '' && alt != title)
                          Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Text(alt, style: caption),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Text(
                [
                  d['airedOn']?['year'] ?? r['year'],
                  r['format'],
                  status,
                  if (d['rating'] != null)
                    d['rating'].toString().toUpperCase().replaceAll('_', '-'),
                  if ((episodes ?? 0) > 0) '$episodes сер.',
                  if ((d['duration'] ?? 0) > 0) '${d["duration"]} мин',
                ].where((v) => v != null && v != '').join('   ·   '),
                style: caption.copyWith(height: 1.7),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget actions() => Wrap(
    alignment: WrapAlignment.spaceAround,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      IconButton(
        tooltip: 'В список',
        onPressed: bookmark,
        icon: Icon(
          widget.saved() ? Icons.bookmark : Icons.bookmark_add_outlined,
        ),
      ),
      IconButton(
        tooltip: 'Категория',
        onPressed: () => pickList(context, lib, r),
        icon: const Icon(Icons.playlist_add_rounded),
      ),
      IconButton(
        tooltip: 'Избранное',
        onPressed: favorite,
        icon: Icon(
          widget.loved() ? Icons.favorite : Icons.favorite_outline,
          color: widget.loved() ? coral : null,
        ),
      ),
      IconButton(
        tooltip: 'Оценить',
        onPressed: rate,
        icon: Icon(
          score == null ? Icons.star_outline_rounded : Icons.star_rounded,
          color: gold,
        ),
      ),
      FutureBuilder<Json>(
        future: reaction,
        builder: (_, s) {
          final state = counts ?? s.data;
          if (state == null) return const SizedBox.shrink();
          final liked = state['liked'] == true;
          return TextButton.icon(
            onPressed: changing ? null : () => toggleHeart(liked),
            icon: Icon(liked ? Icons.thumb_up : Icons.thumb_up_outlined),
            label: Text('${state["likes"]}'),
          );
        },
      ),
      IconButton(
        tooltip: 'Комментарии',
        onPressed: () => select(4),
        icon: const Icon(Icons.chat_bubble_outline_rounded),
      ),
    ],
  );
  Widget description(Json d) {
    final text = russian(d['info']) ?? russian(r['info']);
    final genres = [
      for (final g in d['genres'] ?? [])
        if (g['russian'] != null) g['russian'],
    ];
    final trailer = (d['videos'] as List? ?? [])
        .where((v) => v['kind'] == 'pv')
        .map((v) => Uri.tryParse(v['url'] ?? ''))
        .whereType<Uri>()
        .where(
          (u) =>
              u.scheme == 'https' &&
              const [
                'youtube.com',
                'www.youtube.com',
                'youtu.be',
                'vk.com',
              ].contains(u.host),
        )
        .firstOrNull;
    final tags = (genres.isEmpty ? r['genres'] as List? ?? [] : genres)
        .whereType<String>()
        .where((e) => e.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (text != null && text.isNotEmpty) ...[
          section('Описание'),
          LayoutBuilder(
            builder: (c, b) {
              const style = TextStyle(
                fontSize: 15,
                height: 1.58,
                color: Color(0xffd0daeb),
              );
              final painter = TextPainter(
                text: TextSpan(
                  text: text,
                  style: DefaultTextStyle.of(c).style.merge(style),
                ),
                textDirection: Directionality.of(c),
                textScaler: MediaQuery.textScalerOf(c),
                maxLines: 4,
              )..layout(maxWidth: b.maxWidth);
              final more = painter.didExceedMaxLines;
              painter.dispose();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topLeft,
                    child: Text(
                      text,
                      style: style,
                      maxLines: expanded ? null : 4,
                      overflow: expanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                    ),
                  ),
                  if (more)
                    TextButton(
                      onPressed: expandDescription,
                      child: Text(expanded ? 'Свернуть' : 'Читать полностью'),
                    ),
                ],
              );
            },
          ),
        ],
        if (tags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              tags.join('   /   '),
              style: caption.copyWith(color: ice, height: 1.65),
            ),
          ),
        if (trailer != null)
          TextButton.icon(
            onPressed: () => openWeb(trailer),
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Трейлер'),
          ),
      ],
    );
  }

  Future<void> openWeb(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) feedbackMessage(context, 'Не удалось открыть ссылку');
  }

  Widget seasons(Json d) {
    final related = relations(
      d,
    ).where((v) => sid(v) != sid(r) && sid(v) != d['sid']).toList();
    if (related.isEmpty) return const SizedBox.shrink();
    final items = [
      ...related,
      <String, dynamic>{
        ...r,
        'date': airDate(d.isEmpty ? r : d),
        'current': true,
        'episodeCount': d['episodes'] ?? r['episodeCount'],
      },
    ]..sort((a, b) => a['date'].compareTo(b['date']));
    return Column(
      children: [
        section('Сезоны и продолжения'),
        SizedBox(
          height: 186 + MediaQuery.textScalerOf(context).scale(84),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemExtent: 144,
            itemCount: items.length,
            itemBuilder: (_, i) {
              final row = items[i];
              final current = row['current'] == true;
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: InkWell(
                  onTap: current ? null : () => widget.open(row),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: current
                                ? Border.all(color: ice, width: 2)
                                : null,
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              cover(row),
                              if (current)
                                const Align(
                                  alignment: Alignment.bottomCenter,
                                  child: ColoredBox(
                                    color: Color(0xffb3ecff),
                                    child: Padding(
                                      padding: EdgeInsets.all(5),
                                      child: Text(
                                        'Открыто',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        titleOnly(row),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: current ? ice : null,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        [
                          row['year'],
                          if ((row['episodeCount'] ?? 0) > 0)
                            '${row["episodeCount"]} сер.',
                        ].whereType<String>().where((t) => t != '').join(' · '),
                        style: caption,
                      ),
                      if (!current)
                        Text(
                          row['relation'] ?? '',
                          style: caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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

  Widget releases(bool rail, Json d) => FutureBuilder<List<Release>>(
    future: data.voices,
    builder: (c, s) {
      if (!s.hasData) return rail ? const SizedBox.shrink() : const _Bones();
      final list = s.requireData;
      if (list.isEmpty) {
        if (!rail)
          return OutlinedButton.icon(
            onPressed: () => select(1),
            icon: const Icon(Icons.info_outline),
            label: const Text('Серии и доступность'),
          );
        final count = airedCount(r, d);
        if (count == 0) return const SizedBox.shrink();
        return section(
          'Серии',
          end: TextButton(
            onPressed: () => select(1),
            child: Text('Все серии · $count'),
          ),
        );
      }
      final pref = lib.p.getString(lib.key('voice'));
      final v =
          list.where((e) => e.item['source'] == pref).firstOrNull ??
          list.where((e) => e.item['key'] == r['key']).firstOrNull ??
          list.first;
      final key = v.item['key'];
      int? read(String k) => lib.p.getInt(lib.key('$k:$key'));
      final last = read('last');
      final resume = last != null && read('done') != 1;
      final i = (last ?? 0).clamp(0, v.parts.length - 1);
      final dur = read('duration') ?? 0, pos = read('pos') ?? 0;
      if (!rail)
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Material(
            color: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xffb3efff), Color(0xff86baff)],
                ),
                borderRadius: BorderRadius.circular(19),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(19),
                onTap: () => openPlayer(v, list),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.play_circle_fill_rounded,
                        color: Color(0xff0e2546),
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              resume ? 'Продолжить просмотр' : 'Смотреть',
                              style: heading.copyWith(
                                color: const Color(0xff081932),
                                fontSize: 17,
                              ),
                            ),
                            if (resume) ...[
                              Text(
                                [
                                  v.parts[i].name,
                                  if (pos > 0)
                                    '${pos ~/ 60}:${(pos % 60).toString().padLeft(2, "0")}',
                                ].join(' · '),
                                style: caption.copyWith(
                                  color: const Color(0xff19385e),
                                ),
                              ),
                              if (dur > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: LinearProgressIndicator(
                                    value: (pos / dur).clamp(0, 1),
                                    color: const Color(0xff204573),
                                    backgroundColor: Colors.white54,
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xff153255),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          section(
            'Серии',
            end: TextButton(
              onPressed: () => select(1),
              child: Text('Все серии · ${v.parts.length}'),
            ),
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final release in list)
                ChoiceChip(
                  showCheckmark: false,
                  avatar: release == v
                      ? const Icon(Icons.graphic_eq, size: 16)
                      : null,
                  label: Text(release.item['source']),
                  selected: release == v,
                  onSelected: (_) {
                    lib.p.setString(lib.key('voice'), release.item['source']);
                    refreshPage();
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 126 + MediaQuery.textScalerOf(context).scale(74),
            child: ListView.builder(
              key: PageStorageKey('episodes:$key'),
              scrollDirection: Axis.horizontal,
              itemExtent: 218,
              cacheExtent: 220,
              itemCount: v.parts.length,
              itemBuilder: (_, n) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: EpisodePreview(
                  v.item,
                  v.parts[n],
                  lib.p,
                  lib.id,
                  () => openPlayer(v, list, n),
                  frame: frameFor(list, list.indexOf(v), n),
                  active: resume && n == i,
                  wide: true,
                  minutes: d['duration'] ?? 0,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
  Widget localStats(bool ratings) => FutureBuilder<Json>(
    future: stats,
    builder: (_, s) {
      if (s.hasError && !ratings)
        return TextButton.icon(
          onPressed: reloadStats,
          icon: const Icon(Icons.refresh),
          label: const Text('Обновить статистику AniLux'),
        );
      final m = s.data;
      if (m == null) return const SizedBox.shrink();
      if (ratings && (m['distribution'] as List? ?? []).isNotEmpty) {
        return Audience(
          const {},
          m['distribution'],
          average: (m['average'] as num?)?.toDouble(),
        );
      }
      if (ratings)
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Оценки AniLux', style: heading),
              if (m['average'] != null) FrostRating(m['average']),
              if (m['ratings'] != null)
                Text('Голосов · ${m["ratings"]}', style: caption),
            ],
          ),
        );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          section('Зрители AniLux'),
          FutureBuilder<Json>(
            future: reaction,
            builder: (_, x) => numbers({
              'Смотрели от 30 с': m['viewers'],
              'В избранном': m['favorites'],
              'Лайки': (counts ?? x.data)?['likes'],
            }),
          ),
        ],
      );
    },
  );
  String role(Json row) => isLead(row)
      ? 'Главная роль'
      : (row['rolesEn'] ?? row['roles'] ?? []).contains('Supporting')
      ? 'Второй план'
      : 'Персонаж';
  void character(Json row) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => CharacterPage(row, lib, widget.open)),
  );
  Widget castPreview() => FutureBuilder<List<Json>>(
    future: cast,
    builder: (_, s) {
      final rows = s.data ?? [];
      if (rows.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          section('Персонажи'),
          SizedBox(
            height: 176 + MediaQuery.textScalerOf(context).scale(87),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: rows.length,
              itemExtent: 148,
              cacheExtent: 160,
              itemBuilder: (_, i) {
                final row = rows[i];
                final Json p = row['character'];
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: InkWell(
                    onTap: () => character(row),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(34),
                              topRight: Radius.circular(14),
                              bottomRight: Radius.circular(34),
                              bottomLeft: Radius.circular(14),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                cover({'photo': p['poster']?['mainUrl']}),
                                const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Color(0x77082445),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          personName(p),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          role(row),
                          style: caption.copyWith(
                            color: isLead(row) ? ice : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          TextButton(
            onPressed: () => select(2),
            child: Text('Все персонажи · ${rows.length}  ›'),
          ),
        ],
      );
    },
  );
  Widget castList() => FutureBuilder<List<Json>>(
    future: cast,
    builder: (_, s) {
      if (s.hasError)
        return const Center(child: Text('Не удалось загрузить персонажей'));
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final rows = s.requireData;
      if (rows.isEmpty)
        return const Center(child: Text('Данных о персонажах пока нет'));
      return ListView.builder(
        itemCount: rows.length,
        itemBuilder: (_, i) {
          final row = rows[i];
          final Json p = row['character'];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 6,
            ),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 46,
                height: 56,
                child: cover({'photo': p['poster']?['mainUrl']}),
              ),
            ),
            title: Text(personName(p)),
            subtitle: Text(role(row)),
            onTap: () => character(row),
          );
        },
      );
    },
  );
  Widget crew(Json d) {
    final companies = (d['companies'] as List? ?? [])
        .whereType<Json>()
        .toList();
    final rows = (d['crew'] as List? ?? []).whereType<Json>().toList();
    if (companies.isEmpty && rows.isEmpty) return const SizedBox.shrink();
    Widget line(Json p, bool company) {
      final url = company ? p['imageUrl'] : p['poster']?['mainUrl'];
      final uri = Uri.tryParse(p['url'] ?? '');
      final canOpen =
          uri != null && uri.scheme == 'https' && uri.host == 'shikimori.io';
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: SizedBox(
          width: 48,
          height: 48,
          child: url == null
              ? Icon(
                  company ? Icons.business_rounded : Icons.person_outline,
                  color: ice,
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ColoredBox(
                    color: company ? Colors.white : Colors.white10,
                    child: shot(
                      url,
                      width: 144,
                      fit: company ? BoxFit.contain : BoxFit.cover,
                    ),
                  ),
                ),
        ),
        title: Text(
          personName(p),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(company ? 'Студия' : p['job'], style: caption),
        trailing: company || canOpen
            ? Icon(company ? Icons.chevron_right : Icons.open_in_new, size: 18)
            : null,
        onTap: company
            ? () => studio(p)
            : canOpen
            ? () => openWeb(uri)
            : null,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        section('Создатели и студии'),
        for (final company in companies) line(company, true),
        for (final person in rows.take(6)) line(person, false),
        if (rows.length > 6)
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: Text('Создатели · ${rows.length}')),
                  body: SafeArea(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      itemCount: rows.length,
                      itemBuilder: (_, i) => line(rows[i], false),
                    ),
                  ),
                ),
              ),
            ),
            child: Text('Все создатели · ${rows.length}  ›'),
          ),
      ],
    );
  }
}
