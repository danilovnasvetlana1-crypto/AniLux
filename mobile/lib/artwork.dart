import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'catalog.dart';

List<String> artworkUrls(Json item) {
  final id = item['key']?.toString().split(':').last;
  return <String>{
    for (final url in [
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
  int retry = 0;
  static final panoramas = <String, Future<Json?>>{};
  Future<Json?> panorama(String key) {
    if (panoramas.length > 24) panoramas.remove(panoramas.keys.first);
    return panoramas.putIfAbsent(
      key,
      () => byReleaseKey(
        key,
      ).timeout(const Duration(seconds: 9), onTimeout: () => null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final urls = artworkUrls(widget.item);
    final key = widget.item['key'];
    if (widget.banner && key is String && key.startsWith('libria:')) {
      return LayoutBuilder(
        builder: (_, bounds) {
          if (bounds.maxWidth < bounds.maxHeight * .85) return show(urls, 0);
          return FutureBuilder<Json?>(
            future: panorama(key),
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

  Widget show(List<String> urls, int i) {
    if (i >= urls.length)
      return ColoredBox(
        color: const Color(0xff172443),
        child: Center(
          child: IconButton(
            tooltip: 'Загрузить постер повторно',
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: () => setState(() => retry++),
          ),
        ),
      );
    final url = urls[i];
    return Image(
      key: ValueKey('$url/$retry'),
      image: ResizeImage.resizeIfNeeded(
        widget.banner
            ? (MediaQuery.sizeOf(context).width *
                      MediaQuery.devicePixelRatioOf(context))
                  .ceil()
                  .clamp(480, 1280)
            : (148 * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(
                220,
                480,
              ),
        null,
        retry == 0 ? CachedNetworkImageProvider(url) : NetworkImage(url),
      ),
      fit: BoxFit.cover,
      alignment: widget.banner ? const Alignment(0, -.65) : Alignment.center,
      filterQuality: FilterQuality.medium,
      frameBuilder: (_, child, frame, sync) => frame == null
          ? const ColoredBox(
              color: Color(0xff152446),
              child: Center(
                child: Icon(Icons.image_outlined, color: Colors.white24),
              ),
            )
          : sync || MediaQuery.disableAnimationsOf(context)
          ? child
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 230),
              builder: (_, v, body) => Opacity(opacity: v, child: body),
              child: child,
            ),
      errorBuilder: (_, e, s) => show(urls, i + 1),
    );
  }
}
