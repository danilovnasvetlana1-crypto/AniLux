import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'catalog.dart';
import 'design.dart';
import 'library.dart';

Widget shot(String? url, {int width = 360, BoxFit fit = BoxFit.cover}) {
  const blank = ColoredBox(
    color: Color(0xff12223b),
    child: Center(child: Icon(Icons.movie_outlined, color: ice)),
  );
  if (url == null || !url.startsWith('https://')) return blank;
  return CachedNetworkImage(
    imageUrl: url,
    memCacheWidth: width,
    fadeInDuration: const Duration(milliseconds: 120),
    fit: fit,
    placeholder: (_, _) => blank,
    errorWidget: (_, _, _) => blank,
  );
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
            shot(hidden ? null : frame ?? ep.still, width: wide ? 400 : 224),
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
