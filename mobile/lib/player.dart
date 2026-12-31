import 'design.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'catalog.dart';

class Episodes extends StatefulWidget {
  final Json item;
  final VoidCallback onPlay;
  const Episodes(this.item, {super.key, required this.onPlay});
  @override
  State<Episodes> createState() => _Episodes();
}

class _Episodes extends State<Episodes> {
  late var data = load();
  Future<List<Episode>> load() =>
      episodes(widget.item).timeout(const Duration(seconds: 20));
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Episode>>(
    future: data,
    builder: (ctx, snap) {
      if (snap.connectionState != ConnectionState.done)
        return const LinearProgressIndicator();
      if (snap.hasError)
        return TextButton(
          onPressed: () => setState(() => data = load()),
          child: const Text('Загрузить серии повторно'),
        );
      final items = snap.requireData;
      if (items.isEmpty) return const Text('Нет доступных серий');
      return SizedBox(
        height: 58,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, i) => const SizedBox(width: 8),
          itemBuilder: (_, i) => Center(
            child: FilledButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: Text(items[i].name),
              onPressed: () {
                widget.onPlay();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Player(
                      items[i],
                      '${widget.item['key']}:${items[i].name}',
                      items[i].streams.keys.first,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    },
  );
}

class Player extends StatefulWidget {
  final Episode episode;
  final String progressKey, quality;
  const Player(this.episode, this.progressKey, this.quality, {super.key});
  @override
  State<Player> createState() => _Player();
}

class _Player extends State<Player> {
  late final controller = VideoPlayerController.networkUrl(
    widget.episode.streams[widget.quality]!,
  );
  late final Future<void> ready;
  SharedPreferences? prefs;
  int last = 0;
  void save({bool force = false}) {
    final v = controller.value;
    if (!v.isInitialized || v.hasError) return;
    final seconds = v.position.inSeconds;
    if (!force && (seconds - last).abs() < 5) return;
    last = seconds;
    prefs?.setInt(widget.progressKey, v.isCompleted ? 0 : seconds);
  }

  Future<void> start() async {
    prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    await controller.initialize().timeout(const Duration(seconds: 30));
    if (!mounted) return;
    final seconds = prefs!.getInt(widget.progressKey) ?? 0;
    if (seconds > 0 && seconds < controller.value.duration.inSeconds) {
      await controller.seekTo(Duration(seconds: seconds));
    }
    if (!mounted) return;
    controller.addListener(save);
    await controller.play();
  }

  @override
  void initState() {
    super.initState();
    ready = start();
  }

  @override
  void dispose() {
    save(force: true);
    controller.removeListener(save);
    controller.dispose();
    super.dispose();
  }

  String time(Duration d) => d.toString().split('.').first;
  @override
  Widget build(BuildContext context) {
    const error = Text('Источник не смог воспроизвести серию');
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.episode.name),
        actions: [
          PopupMenuButton<String>(
            initialValue: widget.quality,
            onSelected: (quality) {
              save(force: true);
              controller.pause();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      Player(widget.episode, widget.progressKey, quality),
                ),
              );
            },
            itemBuilder: (_) => [
              for (final quality in widget.episode.streams.keys)
                PopupMenuItem(value: quality, child: Text(quality)),
            ],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                widget.quality,
                style: caption.copyWith(color: lilac),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: FutureBuilder<void>(
            future: ready,
            builder: (_, snap) {
              if (snap.hasError) return error;
              if (snap.connectionState != ConnectionState.done)
                return const CircularProgressIndicator();
              return ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: controller,
                builder: (_, v, child) {
                  if (v.hasError) return error;
                  return Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: v.aspectRatio,
                            child: VideoPlayer(controller),
                          ),
                        ),
                      ),
                      if (v.isBuffering) const LinearProgressIndicator(),
                      VideoProgressIndicator(
                        /* colors set below */
                        controller,
                        allowScrubbing: true,
                        colors: const VideoProgressColors(
                          playedColor: purple,
                          bufferedColor: Colors.white30,
                          backgroundColor: panel,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: v.isPlaying
                                ? controller.pause
                                : controller.play,
                            icon: Icon(
                              v.isPlaying ? Icons.pause : Icons.play_arrow,
                            ),
                          ),
                          Text('${time(v.position)} / ${time(v.duration)}'),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
