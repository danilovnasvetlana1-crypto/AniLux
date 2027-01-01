part of 'player.dart';

extension _Deck on _Player {
  void toggleFull() {
    final enter = !full;
    update(() {
      full = enter;
      locked = false;
      visible = true;
    });
    SystemChrome.setPreferredOrientations(
      enter
          ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
          : [],
    );
    SystemChrome.setEnabledSystemUIMode(
      enter ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    schedule();
  }

  Future<List<Release>> loadOptions() async {
    final list = <Release>[(item: widget.item, parts: widget.episodes)];
    try {
      final source = widget.item['key'].startsWith('vost:')
          ? Source.libria
          : Source.vost;
      final alt = await findTitle(widget.item, source);
      if (alt != null && mounted) {
        final parts = await episodes(alt).timeout(const Duration(seconds: 14));
        if (parts.isNotEmpty) list.add((item: alt, parts: parts));
      }
    } catch (_) {}
    return list;
  }

  int match(Release v, int i) {
    if (v.item['key'] == widget.item['key']) return i;
    return matchingEpisode(v.parts, widget.episodes[i]);
  }

  void replaceRelease(Release v, {int? start, List<Release>? choices}) {
    if (!mounted || prefs == null) return;
    final lib = libraryFor(prefs!, owner);
    if (start != null) {
      lib.number(
        '${v.item["key"]}:${v.parts[start].name}',
        controller.value.position.inSeconds,
      );
      lib.p.setString(lib.key('voice'), v.item['source']);
    }
    lib.list('history', [
      v.item,
      ...lib.rows('history').where((r) => r['key'] != v.item['key']).take(79),
    ]);
    lib.changes.value++;
    controller.pause();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => Player(
          v.item,
          v.parts,
          initialEpisode: start,
          options: choices,
          details: start == null ? null : details,
        ),
      ),
    );
  }

  Future<void> chooseVoice() async {
    final list = await options;
    if (!mounted) return;
    final available = list.where((v) => match(v, index) >= 0).toList();
    final chosen = await showModalBottomSheet<Release>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Озвучка серии', style: heading),
            for (final v in available)
              ListTile(
                title: Text(v.item['source']),
                subtitle: Text('Серий · ${v.parts.length}'),
                trailing: v.item['key'] == widget.item['key']
                    ? const Icon(Icons.check, color: ice)
                    : null,
                onTap: () => Navigator.pop(c, v),
              ),
          ],
        ),
      ),
    );
    if (!mounted || chosen == null) return;
    final next = match(chosen, index);
    if (next >= 0 && chosen.item['key'] != widget.item['key'])
      replaceRelease(chosen, start: next, choices: list);
  }

  Future<void> seasons() async {
    final d = await details;
    if (!mounted) return;
    final related = <Json>[];
    for (final rel in d['related'] ?? []) {
      final a = rel['anime'];
      if (a == null ||
          !['Продолжение', 'Предыстория'].contains(rel['relationRu']) ||
          !['tv', 'ona', 'ova', 'tv_short'].contains(a['kind']))
        continue;
      related.addAll(
        parseDiscovery({
          'popular': [a],
        }).first,
      );
    }
    if (related.isEmpty) {
      flash('Нет связанных сезонов');
      return;
    }
    final selected = await showModalBottomSheet<Json>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final item in related)
              ListTile(
                title: Text(titleOnly(item)),
                subtitle: Text(item['year']),
                onTap: () => Navigator.pop(c, item),
              ),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    flash('Проверяем серии…');
    final v = await resolveRelease(selected);
    if (!mounted) return;
    if (v == null) {
      flash('Серии недоступны');
      return;
    }
    replaceRelease(v);
  }

  Widget compactControls() => ValueListenableBuilder<VideoPlayerValue>(
    valueListenable: controller,
    builder: (_, v, child) => Stack(
      children: [
        const Align(alignment: Alignment.topLeft, child: BackButton()),
        Align(
          alignment: Alignment.topRight,
          child: IconButton(
            tooltip: 'Во весь экран',
            onPressed: toggleFull,
            icon: const Icon(Icons.fullscreen),
          ),
        ),
        if (v.isInitialized && !v.hasError) ...[
          Center(
            child: IconButton.filled(
              onPressed: () {
                v.isPlaying ? controller.pause() : controller.play();
                schedule();
              },
              icon: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: VideoProgressIndicator(
              controller,
              allowScrubbing: true,
              colors: const VideoProgressColors(playedColor: ice),
            ),
          ),
        ],
      ],
    ),
  );
  Widget deck() {
    final parts = widget.episodes;
    final rows = [
      for (final (i, e) in parts.indexed)
        if (episodeMatches(
          e,
          filter,
          prefs?.getInt(
                scope(owner, 'watched:${widget.item["key"]}:${e.name}'),
              ) ==
              1,
          query,
        ))
          i,
    ];
    return SafeArea(
      child: LayoutBuilder(
        builder: (_, area) => Column(
          children: [
            SizedBox(
              height: (area.maxWidth * 9 / 16).clamp(0.0, area.maxHeight * .48),
              width: double.infinity,
              child: ColoredBox(color: Colors.black, child: movie()),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: 1 + (rows.isEmpty ? 1 : rows.length),
                itemBuilder: (_, k) {
                  if (k == 0)
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titleOnly(widget.item),
                          style: heading,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(episode.name, style: secondaryLabel),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              TextButton.icon(
                                onPressed: voices,
                                icon: const Icon(Icons.graphic_eq),
                                label: Text(widget.item['source']),
                              ),
                              TextButton.icon(
                                onPressed: qualities,
                                icon: const Icon(Icons.hd_outlined),
                                label: Text(quality ?? 'Авто · $currentStream'),
                              ),
                              TextButton.icon(
                                onPressed: seasons,
                                icon: const Icon(Icons.layers_outlined),
                                label: const Text('Сезоны'),
                              ),
                            ],
                          ),
                        ),
                        TextField(
                          controller: episodeSearch,
                          onChanged: (s) => update(() => query = s),
                          decoration: InputDecoration(
                            suffixIcon: query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Очистить поиск',
                                    icon: const Icon(Icons.close),
                                    onPressed: () {
                                      episodeSearch.clear();
                                      update(() => query = '');
                                    },
                                  ),
                            prefixIcon: const Icon(Icons.search),
                            hintText: 'Номер или название серии',
                          ),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final (i, label) in [
                                'Все',
                                'Не просмотрены',
                                'Просмотрены',
                              ].indexed)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(label),
                                    selected: i == filter,
                                    onSelected: (_) => update(() => filter = i),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  if (rows.isEmpty) return const Text('Нет подходящих серий');
                  final i = rows[k - 1];
                  return FutureBuilder<List<Release>>(
                    future: options,
                    builder: (_, snap) {
                      String? frame = parts[i].still;
                      for (final v in snap.data ?? <Release>[]) {
                        if (frame != null) break;
                        final n = match(v, i);
                        if (n >= 0) frame = v.parts[n].still;
                      }
                      return FutureBuilder<Json>(
                        future: details,
                        builder: (_, meta) => EpisodePreview(
                          minutes: meta.data?["duration"] ?? 0,
                          widget.item,
                          parts[i],
                          prefs,
                          owner,
                          () {
                            if (i != index) change(i);
                          },
                          frame: frame,
                          active: i == index,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
