import 'dart:async';
import 'ice_ui.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'catalog.dart';

List<String> artworkUrls(Json item) {
  final id = item['key']?.toString().split(':').last;
  return <String>{
    for (final url in [
      if (item['photo'] is String &&
          item['photo'].startsWith('/uploads/poster/animes/'))
        'https://img.shikiimg.com${item['photo']}',
      for (final field in ['photo', 'small', 'backup'])
        if (item[field] is String && (item[field] as String).startsWith('/'))
          Uri.parse(shiki).resolve(item[field]).toString(),
      item['photo'],
      item['backup'],
      item['small'],
      if (item['source'] == 'Shikimori' && id != null)
        '$shiki/system/animes/original/$id.jpg',
    ])
      if (url is String &&
          url.startsWith('https://') &&
          Uri.tryParse(url)?.path.isNotEmpty == true)
        url,
  }.toList();
}

void warmArtwork(BuildContext context, List<Json> rows) {
  if (saveTraffic.value) return;
  for (final r in rows.take(2)) {
    final url = artworkUrls(r).firstOrNull;
    if (url != null)
      precacheImage(
        ResizeImage.resizeIfNeeded(
          (MediaQuery.sizeOf(context).width *
                  MediaQuery.devicePixelRatioOf(context))
              .ceil()
              .clamp(480, 1280),
          null,
          CachedNetworkImageProvider(url),
        ),
        context,
        onError: (_, s) {},
      );
  }
}

class Artwork extends StatefulWidget {
  final Json item;
  final bool banner;
  const Artwork(this.item, {super.key, this.banner = false});
  @override
  State<Artwork> createState() => _Artwork();
}

class _Artwork extends State<Artwork> {
  final stalled = <String>{};
  int retry = 0;
  Future<List<String>>? recovery;
  Future<List<String>> recover(List<String> old) async {
    final r = widget.item;
    if (widget.banner && r['key'] is String) {
      final release = await panorama(r['key']);
      if (!mounted || widget.item != r) return [];
      if (release != null) {
        final alternatives = artworkUrls(
          release,
        ).where((url) => !old.contains(url)).toList();
        if (alternatives.isNotEmpty) return alternatives;
      }
    }
    final id = sid(r);
    if (id != null && int.tryParse(id) != null) {
      final copy = <String, dynamic>{'key': 'shiki:$id'};
      await enhance([copy]).timeout(const Duration(seconds: 9));
      final found = artworkUrls(copy).where((v) => !old.contains(v)).toList();
      if (found.isNotEmpty) return found;
    }

    return old.take(1).toList();
  }

  @override
  void didUpdateWidget(Artwork old) {
    super.didUpdateWidget(old);
    if (old.item['key'] != widget.item['key'] ||
        old.item['photo'] != widget.item['photo']) {
      stalled.clear();
      retry = 0;
      recovery = null;
    }
  }

  static final panoramas = <String, Future<Json?>>{};
  static final expiry = <String, DateTime>{};
  Future<Json?> panorama(String key) {
    final now = DateTime.now();
    panoramas.removeWhere((k, _) => expiry[k]?.isBefore(now) ?? true);
    expiry.removeWhere((k, _) => !panoramas.containsKey(k));
    if (panoramas.length >= 24 && !panoramas.containsKey(key))
      panoramas.remove(panoramas.keys.first);
    return panoramas.putIfAbsent(key, () async {
      expiry[key] = now.add(const Duration(minutes: 15));
      final row = await byReleaseKey(
        key,
      ).timeout(const Duration(seconds: 9), onTimeout: () => null);
      if (row == null) {
        panoramas.remove(key);
      }
      return row;
    });
  }

  @override
  Widget build(BuildContext context) {
    final urls = artworkUrls(widget.item);
    final key = widget.item['key'];
    if (saveTraffic.value || !widget.banner) {
      final raw = widget.item['small'];
      final small = raw is String && raw.startsWith('/')
          ? Uri.parse(shiki).resolve(raw).toString()
          : raw;
      if (small is String && urls.remove(small)) urls.insert(0, small);
      return show(urls, 0);
    }
    if (widget.banner && key is String && key.startsWith('libria:')) {
      return LayoutBuilder(
        builder: (_, bounds) {
          if (bounds.maxWidth < bounds.maxHeight * .85) return show(urls, 0);
          return FutureBuilder<Json?>(
            future: widget.item['wide'] == null ? panorama(key) : null,
            builder: (_, s) {
              final wide = widget.item['wide'] ?? s.data?['wide'];
              return show([
                if (wide is String && wide.startsWith('https://')) wide,
                ...urls,
              ], 0);
            },
          );
        },
      );
    }
    return show(urls, 0);
  }

  Widget show(List<String> urls, int i, {bool recovered = false}) {
    if (i >= urls.length &&
        !recovered &&
        retry == 0 &&
        (widget.banner || sid(widget.item) != null)) {
      return FutureBuilder<List<String>>(
        future: recovery ??= recover(urls),
        builder: (_, snap) => snap.connectionState == ConnectionState.done
            ? show(snap.data ?? [], 0, recovered: true)
            : const IceLoading(ColoredBox(color: Color(0xff203d61))),
      );
    }
    if (i >= urls.length)
      return ColoredBox(
        color: const Color(0xff172443),
        child: Center(
          child: IconButton(
            tooltip: 'Загрузить постер повторно',
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: () => setState(() {
              stalled.clear();
              recovery = null;
              panoramas.remove(widget.item["key"]);
              retry++;
            }),
          ),
        ),
      );
    final url = urls[i];
    if (stalled.contains(url)) return show(urls, i + 1, recovered: recovered);
    return LayoutBuilder(
      builder: (context, bounds) => Image(
        key: ValueKey('$url/$retry'),
        image: ResizeImage.resizeIfNeeded(
          widget.banner
              ? ((bounds.hasBoundedWidth
                            ? bounds.maxWidth
                            : MediaQuery.sizeOf(context).width) *
                        MediaQuery.devicePixelRatioOf(context))
                    .ceil()
                    .clamp(240, 1280)
              : (((bounds.hasBoundedWidth ? bounds.maxWidth : 148) *
                                MediaQuery.devicePixelRatioOf(context) /
                                48)
                            .ceil() *
                        48)
                    .clamp(96, 480),
          null,
          CachedNetworkImageProvider(url),
        ),
        fit: BoxFit.cover,
        alignment: widget.banner ? const Alignment(0, -.65) : Alignment.center,
        filterQuality: FilterQuality.medium,
        frameBuilder: (_, child, frame, sync) => frame == null
            ? _WaitingArt(
                key: ValueKey(url),
                onTimeout: () {
                  if (mounted) setState(() => stalled.add(url));
                },
              )
            : widget.banner || sync || MediaQuery.disableAnimationsOf(context)
            ? child
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 230),
                builder: (_, v, body) => Opacity(opacity: v, child: body),
                child: child,
              ),
        errorBuilder: (_, e, s) => show(urls, i + 1, recovered: recovered),
      ),
    );
  }
}

final saveTraffic = ValueNotifier(false);

class PosterLight extends StatefulWidget {
  final Json item;
  const PosterLight(this.item, {super.key});
  @override
  State<PosterLight> createState() => _PosterLight();
}

class _PosterLight extends State<PosterLight> {
  ImageStream? stream;
  late final listener = ImageStreamListener(
    sample,
    onError: (_, s) => detach(),
  );
  Color glow = const Color(0x282173cf);
  void detach() {
    stream?.removeListener(listener);
    stream = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    refresh();
  }

  @override
  void didUpdateWidget(PosterLight old) {
    super.didUpdateWidget(old);
    if (old.item['photo'] != widget.item['photo']) refresh();
  }

  void refresh() {
    detach();
    if (saveTraffic.value || MediaQuery.disableAnimationsOf(context)) return;
    final url = artworkUrls(widget.item).firstOrNull;
    if (url == null) return;
    stream = ResizeImage(
      CachedNetworkImageProvider(url),
      width: 3,
      height: 3,
    ).resolve(createLocalImageConfiguration(context));
    stream!.addListener(listener);
  }

  Future<void> sample(ImageInfo frame, bool sync) async {
    final key = widget.item['key'];
    detach();
    try {
      final bytes = await frame.image.toByteData();
      if (!mounted ||
          key != widget.item['key'] ||
          bytes == null ||
          bytes.lengthInBytes < 36)
        return;
      int channel(int n) =>
          [
            for (int i = 0; i < 9; i++) bytes.getUint8(i * 4 + n),
          ].reduce((a, b) => a + b) ~/
          9;
      final hue = HSLColor.fromColor(
        Color.fromARGB(255, channel(0), channel(1), channel(2)),
      );
      if (hue.saturation < .08) return;
      setState(
        () => glow = HSLColor.fromAHSL(.21, hue.hue, .76, .56).toColor(),
      );
    } catch (_) {
      // A static cool glow is retained for unsupported image formats.
    } finally {
      frame.dispose();
    }
  }

  @override
  void dispose() {
    detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 680),
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-.45, .68),
          radius: .86,
          colors: [glow, Colors.transparent],
        ),
      ),
    ),
  );
}

class _WaitingArt extends StatefulWidget {
  final VoidCallback onTimeout;
  const _WaitingArt({super.key, required this.onTimeout});
  @override
  State<_WaitingArt> createState() => _WaitingArtState();
}

class _WaitingArtState extends State<_WaitingArt> {
  late final Timer limit;
  @override
  void initState() {
    super.initState();
    limit = Timer(const Duration(seconds: 12), () => widget.onTimeout());
  }

  @override
  void dispose() {
    limit.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff132447), Color(0xff2b537b), Color(0xff142039)],
      ),
    ),
    child: SizedBox.expand(),
  );
}
