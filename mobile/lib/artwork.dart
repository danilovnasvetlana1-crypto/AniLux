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
        CachedNetworkImageProvider(url),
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
  @override
  Widget build(BuildContext context) {
    final urls = artworkUrls(widget.item);
    if (widget.banner &&
        widget.item['wide']?.toString().startsWith('https://') == true)
      urls.insert(0, widget.item['wide']);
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
      image: retry == 0 ? CachedNetworkImageProvider(url) : NetworkImage(url),
      fit: BoxFit.cover,
      alignment: widget.banner ? const Alignment(0, -.65) : Alignment.center,
      filterQuality: FilterQuality.high,
      frameBuilder: (_, child, frame, sync) => frame == null
          ? const ColoredBox(
              color: Color(0xff152446),
              child: Center(
                child: Icon(Icons.image_outlined, color: Colors.white24),
              ),
            )
          : child,
      errorBuilder: (_, e, s) => show(urls, i + 1),
    );
  }
}
