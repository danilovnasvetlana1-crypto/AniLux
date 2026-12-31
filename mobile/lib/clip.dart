import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'catalog.dart';
import 'design.dart';

class ShortClip extends StatefulWidget {
  final Json item;
  final Future<Release?> Function() resolve;
  const ShortClip(this.item, this.resolve, {super.key});
  @override
  State<ShortClip> createState() => _ShortClip();
}

class _ShortClip extends State<ShortClip> {
  VideoPlayerController? video;
  bool busy = false, failed = false;
  void limit() {
    final v = video;
    if (v != null &&
        v.value.isPlaying &&
        v.value.position >= const Duration(seconds: 20))
      v.pause();
  }

  @override
  void dispose() {
    video?.removeListener(limit);
    video?.dispose();
    super.dispose();
  }

  Future<void> start() async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (video == null) {
        final pv = widget.item['pv'];
        final link = pv == null
            ? (await widget.resolve())?.parts.first.streams.values.first
            : Uri.parse(pv);
        if (!mounted) return;
        if (link == null) throw StateError('no clip');
        final v = video = VideoPlayerController.networkUrl(link);
        await v.initialize().timeout(const Duration(seconds: 16));
        if (!mounted) return;
        v.addListener(limit);
      }
      final v = video!;
      if (v.value.isPlaying) {
        await v.pause();
      } else {
        if (v.value.position.inSeconds >= 20 || v.value.isCompleted)
          await v.seekTo(Duration.zero);
        if (mounted && ModalRoute.of(context)?.isCurrent == true)
          await v.play();
      }
    } catch (_) {
      if (mounted) {
        video?.removeListener(limit);
        video?.dispose();
        video = null;
        failed = true;
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = video;
    if (ModalRoute.of(context)?.isCurrent == false &&
        v != null &&
        v.value.isPlaying) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) v.pause();
      });
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Material(
            color: Colors.black,
            child: InkWell(
              onTap: start,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (v == null || busy) ...[
                    cover(widget.item),
                    const ColoredBox(color: Colors.black54),
                    Center(
                      child: busy
                          ? const CircularProgressIndicator()
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.play_circle_outline, size: 42),
                                Text(
                                  failed
                                      ? 'Видео недоступно · Повторить'
                                      : widget.item['pv'] == null
                                      ? 'Превью первой серии · до 20 с'
                                      : 'Трейлер · до 20 с',
                                ),
                              ],
                            ),
                    ),
                  ] else
                    ValueListenableBuilder(
                      valueListenable: v,
                      builder: (_, value, child) => Stack(
                        alignment: Alignment.center,
                        children: [
                          AspectRatio(
                            aspectRatio: value.aspectRatio,
                            child: VideoPlayer(v),
                          ),
                          if (value.hasError)
                            const Text('Ошибка видео')
                          else if (!value.isPlaying)
                            const Icon(Icons.play_circle, size: 44),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
