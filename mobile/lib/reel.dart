import 'ice_ui.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'catalog.dart';
import 'design.dart';
import 'library.dart';

Widget shot(
  String? url, {
  int width = 360,
  BoxFit fit = BoxFit.cover,
  Widget? fallback,
}) {
  if (url != null && url.startsWith('/'))
    url = Uri.parse(shiki).resolve(url).toString();
  if (url == null || !url.startsWith('https://'))
    return fallback ?? const Icon(Icons.movie_outlined);
  final src = url;
  return Image(
    image: ResizeImage(CachedNetworkImageProvider(src), width: width),
    fit: fit,
    frameBuilder: (_, child, frame, _) => frame == null
        ? const IceLoading(ColoredBox(color: Color(0xff203d61)))
        : child,
    errorBuilder: (_, _, _) => fallback ?? _RetryFrame(src, width, fit),
  );
}

class _RetryFrame extends StatefulWidget {
  final String url;
  final int width;
  final BoxFit fit;
  const _RetryFrame(this.url, this.width, this.fit);
  @override
  State<_RetryFrame> createState() => _RetryFrameState();
}

class _RetryFrameState extends State<_RetryFrame> {
  int attempt = 0;
  @override
  Widget build(BuildContext context) {
    Widget button() => Center(
      child: IconButton(
        tooltip: 'Повторить загрузку',
        icon: const Icon(Icons.refresh, color: ice),
        onPressed: () => setState(() => attempt++),
      ),
    );
    if (attempt == 0) return button();
    return Image(
      image: ResizeImage(
        CachedNetworkImageProvider(widget.url),
        width: widget.width,
      ),
      key: ValueKey(attempt),
      fit: widget.fit,
      errorBuilder: (_, _, _) => button(),
    );
  }
}

bool episodeMatches(Episode ep, int filter, bool watched, String query) {
  if (filter == 1 && watched || filter == 2 && !watched) return false;
  final q = query.toLowerCase().trim();
  if (q.isEmpty) return true;
  if (num.tryParse(q) != null) {
    return num.tryParse(episodeNumber(ep) ?? '') == num.tryParse(q);
  }
  return '${ep.name} ${episodeInfo[ep.streams]?["name"] ?? ""}'
      .toLowerCase()
      .contains(q);
}

class EpisodePreview extends StatelessWidget {
  final SharedPreferences? prefs;
  final String? owner, frame;
  final Episode ep;
  final Json item;
  final VoidCallback tap;
  final bool wide, active;
  final int minutes;
  const EpisodePreview(
    this.item,
    this.ep,
    this.prefs,
    this.owner,
    this.tap, {
    super.key,
    this.frame,
    this.minutes = 0,
    this.wide = false,
    this.active = false,
  });
  @override
  Widget build(BuildContext context) {
    final key = '${item["key"]}:${ep.name}';
    int read(String s) => prefs?.getInt(scope(owner, s)) ?? 0;
    final meta = episodeInfo[ep.streams];
    final done = read('watched:$key') == 1;
    final seconds = read('runtime:$key') > 0
        ? read('runtime:$key')
        : int.tryParse('${meta?["seconds"]}') ?? minutes * 60;
    final pos = read(key);
    final hidden = prefs?.getBool(scope(owner, 'hideFrames')) ?? false;
    final pic = ClipRRect(
      borderRadius: BorderRadius.circular(wide ? 20 : 13),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            shot(
              hidden ? null : frame ?? ep.still,
              width: wide ? 640 : 320,
              fallback: Stack(
                fit: StackFit.expand,
                children: [
                  cover(item),
                  Positioned(
                    left: 4,
                    top: 4,
                    child: ColoredBox(
                      color: Colors.black87,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        child: Text(
                          episodeNumber(ep) ?? ep.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.center,
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.black54,
                child: Icon(
                  done
                      ? Icons.check
                      : active
                      ? Icons.equalizer
                      : Icons.play_arrow_rounded,
                  color: ice,
                ),
              ),
            ),
            if (wide)
              Positioned(
                left: 10,
                top: 9,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    child: Text(
                      episodeNumber(ep) ?? ep.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            if (seconds > 0 || done)
              Align(
                alignment: Alignment.bottomCenter,
                child: LinearProgressIndicator(
                  value: done ? 1 : (pos / seconds).clamp(0, 1),
                  color: ice,
                  backgroundColor: Colors.white24,
                ),
              ),
          ],
        ),
      ),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          wide &&
                  meta?['name'] is String &&
                  (meta!['name'] as String).isNotEmpty
              ? meta['name']
              : [ep.name, if (meta?['name'] != null) meta!['name']].join(' · '),
          maxLines: wide ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: active ? ice : Colors.white,
          ),
        ),
        Text(
          [
            if (seconds > 0)
              '${read("runtime:$key") == 0 && meta?["seconds"] == null ? "≈ " : ""}${(seconds / 60).ceil()} мин',
            if (done)
              'Просмотрено'
            else if (pos > 0)
              '${pos ~/ 60}:${(pos % 60).toString().padLeft(2, "0")}',
          ].join(' · '),
          style: secondaryLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
    return InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(wide ? 20 : 13),
      child: wide
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [pic, const SizedBox(height: 5), text],
            )
          : Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(width: 100, child: pic),
                  const SizedBox(width: 12),
                  Expanded(child: text),
                ],
              ),
            ),
    );
  }
}
