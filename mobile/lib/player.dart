import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'mascot.dart';
import 'library.dart';
import 'member.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'design.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'catalog.dart';

class Player extends StatefulWidget {
  final Json item;
  final List<Episode> episodes;
  final String? room;
  final int? initialEpisode;
  final bool host;
  const Player(
    this.item,
    this.episodes, {
    super.key,
    this.room,
    this.initialEpisode,
    this.host = false,
  });
  @override
  State<Player> createState() => _Player();
}

class _Player extends State<Player> {
  Timer? sync;
  bool syncing = false;
  Future<void> tick() async {
    if (syncing || !mounted || !controller.value.isInitialized) return;
    syncing = true;
    try {
      if (widget.host) {
        await db
            .from('ani_rooms')
            .update({
              'ep': index,
              'pos': controller.value.position.inMilliseconds,
              'playing': controller.value.isPlaying,
            })
            .eq('code', widget.room!);
      } else {
        final row = await db.rpc('ani_room', params: {'token': widget.room});
        if (!mounted) return;
        if (row == null) {
          sync?.cancel();
          await controller.pause();
          if (mounted)
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Комната закрыта')));
          return;
        }
        final int ep = row['ep'], pos = row['pos'];
        if (ep != index && ep >= 0 && ep < widget.episodes.length) {
          change(ep);
          return;
        }
        if ((controller.value.position.inMilliseconds - pos).abs() > 2300)
          await controller.seekTo(Duration(milliseconds: pos));
        if (!mounted) return;
        if (row['playing'] && !controller.value.isPlaying)
          await controller.play();
        if (!row['playing'] && controller.value.isPlaying)
          await controller.pause();
      }
    } catch (_) {
      if (mounted && sync != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Сбой синхронизации комнаты'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    } finally {
      syncing = false;
    }
  }

  Future<void> voices() async {
    if (widget.room != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Источник задаёт комната')));
      return;
    }
    final other = widget.item['key'].startsWith('vost:')
        ? Source.libria
        : Source.vost;
    final query = widget.item['title']
        .toString()
        .split(RegExp(r'\[| / '))
        .first
        .trim();
    hide?.cancel();
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => FutureBuilder<List<Json>>(
        future: fetch(other, query, 1).timeout(const Duration(seconds: 15)),
        builder: (_, s) {
          if (s.connectionState != ConnectionState.done)
            return const Center(child: LuxPet(walking: true));
          if (s.hasError || s.data!.isEmpty)
            return const ListTile(title: Text('Другая озвучка не найдена'));
          return ListView(
            shrinkWrap: true,
            children: [
              for (final item in s.data!)
                ListTile(
                  title: Text(item['title']),
                  subtitle: Text('${item["source"]} · ${item["year"]}'),
                  onTap: () async {
                    try {
                      final list = await episodes(
                        item,
                      ).timeout(const Duration(seconds: 15));
                      if (!mounted || !ctx.mounted) return;
                      if (list.length <= index) throw StateError('episode');
                      final start = controller.value.position.inSeconds;
                      final cloud = libraryFor(prefs!, owner);
                      cloud.number('last:${item["key"]}', index, send: false);
                      cloud.number('${item["key"]}:${list[index].name}', start);
                      final recent = cloud.rows('history')
                        ..removeWhere((r) => r['key'] == item['key']);
                      cloud.list('history', [item, ...recent.take(79)]);
                      cloud.changes.value++;
                      Navigator.pop(ctx);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => Player(item, list)),
                      );
                    } catch (_) {
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Эта серия недоступна')),
                        );
                      }
                    }
                  },
                ),
            ],
          );
        },
      ),
    );
    if (mounted) schedule();
  }

  final String? owner = member.value['id'];
  int index = 0;
  bool advancing = false;
  String? quality;
  bool visible = true, locked = false;
  double speed = 1;
  Timer? hide;
  Episode get episode => widget.episodes[index];
  String get progressKey => '${widget.item["key"]}:${episode.name}';
  late VideoPlayerController controller;
  late Future<void> ready;
  SharedPreferences? prefs;
  final meter = WatchMeter();
  bool reported = false;
  Future<void> recordPlay() async {
    try {
      await db.rpc('ani_play', params: {'release_id': widget.item['key']});
    } catch (_) {}
  }

  bool completed = false;
  bool captions = false;
  Future<void> subtitles() async {
    final current = controller;
    try {
      if (captions) {
        await current.setClosedCaptionFile(null);
      } else {
        final picked = await FilePicker.platform.pickFiles(type: FileType.any);
        if (picked == null) return;
        final f = picked.files.single;
        if (f.size > 2000000 ||
            !RegExp(r'\.(vtt|srt)$', caseSensitive: false).hasMatch(f.name))
          throw const FormatException();
        final body = await File(f.path!).readAsString();
        if (!mounted || controller != current) return;
        final ClosedCaptionFile file = f.name.toLowerCase().endsWith('.vtt')
            ? WebVTTCaptionFile(body)
            : SubRipCaptionFile(body);
        if (file.captions.isEmpty) throw const FormatException();
        await current.setClosedCaptionFile(Future.value(file));
      }
      if (mounted && current == controller)
        setState(() => captions = !captions);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Выберите субтитры SRT или VTT в UTF-8 до 2 МБ'),
          ),
        );
    }
  }

  int last = 0;
  void save({bool force = false}) {
    final v = controller.value;
    if (!v.isInitialized || v.hasError) return;
    meter.sample(
      v.position.inMilliseconds,
      v.isPlaying && !v.isBuffering,
      v.playbackSpeed,
    );
    if (!reported &&
        meter.watchedMs >= 30000 &&
        owner != null &&
        owner == db.auth.currentUser?.id) {
      reported = true;
      unawaited(recordPlay());
    }
    if (force) meter.flush();
    if (v.isCompleted &&
        !completed &&
        index == widget.episodes.length - 1 &&
        prefs != null) {
      completed = true;
      final lib = libraryFor(prefs!, owner);
      lib.number('done:${widget.item["key"]}', 1);
    }
    final seconds = v.position.inSeconds;
    if (v.isCompleted &&
        !force &&
        !advancing &&
        index + 1 < widget.episodes.length &&
        (widget.room == null || widget.host)) {
      advancing = true;
      final current = controller;
      scheduleMicrotask(() {
        if (mounted && current == controller) change(index + 1);
      });
    }
    if (!force && !v.isCompleted && (seconds - last).abs() < 5) return;
    last = seconds;
    if (prefs != null) {
      final cloud = libraryFor(prefs!, owner);
      cloud.number('last:${widget.item["key"]}', index, send: false);
      cloud.number(progressKey, v.isCompleted ? 0 : seconds);
    }
  }

  Future<void> start() async {
    final current = controller;
    prefs = await SharedPreferences.getInstance();
    if (!mounted || current != controller) return;
    await controller.initialize().timeout(const Duration(seconds: 30));
    if (!mounted || current != controller) return;
    final seconds = prefs!.getInt(scope(owner, progressKey)) ?? 0;
    if (seconds > 0 && seconds < controller.value.duration.inSeconds) {
      await controller.seekTo(Duration(seconds: seconds));
    }
    if (!mounted || current != controller) return;
    controller.addListener(save);
    await controller.setPlaybackSpeed(speed);
    if (mounted && current == controller) {
      if (widget.room == null || widget.host) {
        await current.play();
      } else {
        await tick();
      }
      schedule();
    }
  }

  void schedule() {
    hide?.cancel();
    hide = Timer(const Duration(seconds: 4), () {
      if (mounted && controller.value.isPlaying)
        setState(() => visible = false);
    });
  }

  void load() {
    captions = false;
    advancing = false;
    last = 0;
    controller = VideoPlayerController.networkUrl(
      episode.streams[quality] ?? episode.streams.values.first,
    );
    ready = start();
  }

  void change(int i, [String? q]) {
    save(force: true);
    controller.removeListener(save);
    controller.dispose();
    setState(() {
      index = i;
      quality = q;
      load();
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.room != null)
      sync = Timer.periodic(const Duration(seconds: 2), (_) => tick());
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    if (widget.room == null) {
      final p = libraryForPlayer();
      index =
          (widget.initialEpisode ??
                  p?.getInt(scope(owner, 'last:${widget.item["key"]}')) ??
                  0)
              .clamp(0, widget.episodes.length - 1);
    }
    load();
  }

  SharedPreferences? libraryForPlayer() => libraries[owner]?.p;
  @override
  void dispose() {
    sync?.cancel();
    hide?.cancel();
    save(force: true);
    controller.removeListener(save);
    controller.dispose();
    SystemChrome.setPreferredOrientations([]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  String time(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, "0")}:${(d.inSeconds % 60).toString().padLeft(2, "0")}';
  void choices(List<String> options, ValueChanged<int> select) {
    hide?.cancel();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (c) => ListView.builder(
        shrinkWrap: true,
        itemCount: options.length,
        itemBuilder: (_, i) => ListTile(
          title: Text(options[i]),
          onTap: () {
            Navigator.pop(c);
            select(i);
          },
        ),
      ),
    ).whenComplete(schedule);
  }

  void qualities() => choices(
    ['Авто', ...episode.streams.keys],
    (i) => change(index, i == 0 ? null : episode.streams.keys.elementAt(i - 1)),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => visible = !visible);
        schedule();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          FutureBuilder<void>(
            future: ready,
            builder: (_, s) {
              if (s.hasError)
                return const Center(
                  child: Text(
                    'Не удалось загрузить видео. Выберите другое качество.',
                  ),
                );
              if (s.connectionState != ConnectionState.done)
                return const Center(child: LuxPet(walking: true));
              return Center(
                child: AspectRatio(
                  aspectRatio: controller.value.aspectRatio,
                  child: VideoPlayer(controller),
                ),
              );
            },
          ),
          if (captions)
            Positioned(
              bottom: visible ? 92 : 16,
              left: 0,
              right: 0,
              child: ValueListenableBuilder(
                valueListenable: controller,
                builder: (_, v, c) => ClosedCaption(text: v.caption.text),
              ),
            ),
          if (visible && locked)
            Center(
              child: IconButton.filled(
                onPressed: () => setState(() => locked = false),
                icon: const Icon(Icons.lock_open),
              ),
            ),
          if (visible && !locked)
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black87,
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black,
                  ],
                  stops: [0, .32, .62, 1],
                ),
              ),
              child: SafeArea(
                child: ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: controller,
                  builder: (_, v, child) {
                    void jump(int d) {
                      controller.seekTo(v.position + Duration(seconds: d));
                      schedule();
                    }

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: Stack(
                        children: [
                          Align(
                            alignment: Alignment.topCenter,
                            child: Row(
                              children: [
                                const BackButton(),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.item['title'],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${episode.name.toUpperCase()} · ${widget.item["source"]}',
                                        style: caption.copyWith(
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Субтитры SRT / VTT',
                                  icon: Icon(
                                    captions
                                        ? Icons.closed_caption
                                        : Icons.closed_caption_outlined,
                                  ),
                                  onPressed: subtitles,
                                ),
                                IconButton(
                                  onPressed: () =>
                                      setState(() => locked = true),
                                  icon: const Icon(Icons.lock_outline),
                                ),
                                IconButton(
                                  onPressed: qualities,
                                  icon: const Icon(Icons.settings_outlined),
                                ),
                              ],
                            ),
                          ),
                          if (v.isInitialized && !v.hasError)
                            Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: () => jump(-10),
                                    icon: const Icon(Icons.replay_10, size: 30),
                                  ),
                                  const SizedBox(width: 28),
                                  IconButton.filled(
                                    style: IconButton.styleFrom(
                                      backgroundColor: purple,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.all(13),
                                    ),
                                    onPressed: () {
                                      v.isPlaying
                                          ? controller.pause()
                                          : controller.play();
                                      schedule();
                                    },
                                    icon: Icon(
                                      v.isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 40,
                                    ),
                                  ),
                                  const SizedBox(width: 28),
                                  IconButton(
                                    onPressed: () => jump(10),
                                    icon: const Icon(
                                      Icons.forward_10,
                                      size: 30,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (v.hasError)
                            const Center(child: Text('Ошибка воспроизведения')),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      time(v.position),
                                      style: caption.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                    Expanded(
                                      child: Slider(
                                        activeColor: Colors.white,
                                        inactiveColor: Colors.white24,
                                        value: v.position.inMilliseconds
                                            .toDouble()
                                            .clamp(
                                              0.0,
                                              v.duration.inMilliseconds
                                                  .toDouble(),
                                            ),
                                        max: v.duration.inMilliseconds
                                            .toDouble(),
                                        onChanged: (ms) {
                                          controller.seekTo(
                                            Duration(milliseconds: ms.round()),
                                          );
                                          schedule();
                                        },
                                      ),
                                    ),
                                    Text(
                                      time(v.duration),
                                      style: caption.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    children: [
                                      IconButton(
                                        onPressed: index == 0
                                            ? null
                                            : () => change(index - 1),
                                        icon: const Icon(
                                          Icons.skip_previous_outlined,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed:
                                            index + 1 == widget.episodes.length
                                            ? null
                                            : () => change(index + 1),
                                        icon: const Icon(
                                          Icons.skip_next_outlined,
                                        ),
                                      ),
                                      SizedBox(
                                        width:
                                            MediaQuery.sizeOf(context).width *
                                            .22,
                                      ),
                                      pill(
                                        widget.item['source'],
                                        icon: Icons.translate,
                                        tap: voices,
                                      ),
                                      const SizedBox(width: 8),
                                      pill(
                                        '${index + 1} / ${widget.episodes.length}',
                                        icon: Icons.playlist_play,
                                        tap: () => choices(
                                          widget.episodes
                                              .map((e) => e.name)
                                              .toList(),
                                          (i) => change(i),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      pill(
                                        '${speed}×',
                                        icon: Icons.speed,
                                        tap: () {
                                          const speeds = [
                                            .5,
                                            .75,
                                            1.0,
                                            1.25,
                                            1.5,
                                            2.0,
                                          ];
                                          choices(
                                            [for (final x in speeds) '${x}×'],
                                            (i) {
                                              setState(() => speed = speeds[i]);
                                              controller.setPlaybackSpeed(
                                                speed,
                                              );
                                            },
                                          );
                                        },
                                      ),
                                      const SizedBox(width: 8),
                                      pill(
                                        quality ?? 'Авто',
                                        icon: Icons.ondemand_video,
                                        tap: qualities,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
