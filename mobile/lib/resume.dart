import 'package:flutter/material.dart';
import 'artwork.dart';
import 'catalog.dart';
import 'design.dart';
import 'library.dart';

class ResumeRail extends StatefulWidget {
  final String label;
  final Library lib;
  final List<Json> history;
  final ValueChanged<Json> open, watch;
  const ResumeRail(this.lib, this.history, this.open, this.watch, {super.key,this.label="Продолжить просмотр"});
  @override
  State<ResumeRail> createState() => _ResumeRail();
}

class _ResumeRail extends State<ResumeRail> {
  @override
  Widget build(BuildContext context) {
    final l = widget.lib;
    int get(String k) => l.p.getInt(l.key(k)) ?? 0;
    final rows = widget.history
        .where(
          (r) =>
              playable(r) &&
              get('hidden:${r["key"]}') == 0 &&
              get('done:${r["key"]}') == 0,
        )
        .toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SparkTitle(widget.label),
        ),
        SizedBox(
          height: 162,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: rows.length,
            separatorBuilder: (_, i) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final r = rows[i], k = r['key'];
              final index = get('last:$k'),
                  count = get('count:$k'),
                  pos = get('pos:$k'),
                  duration = get('duration:$k');
              final next = index + 1 < count;
              void mark() {
                l.number('pos:$k', 0, send: false);
                l.number('duration:$k', 0, send: false);
                if (next) {
                  l.number('last:$k', index + 1);
                } else {
                  l.number('done:$k', 1);
                }
                setState(() {});
              }

              return SizedBox(
                width: 288,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: GestureDetector(
                    onTap: () => widget.watch(r),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Artwork({
                          ...r,
                          if (l.p.getString(l.key('still:$k:$index')) !=
                              null) ...{
                            'photo': l.p.getString(l.key('still:$k:$index')),
                            'backup': r['photo'],
                            'wide': l.p.getString(l.key('still:$k:$index')),
                          },
                        }, banner: true),
                        const DecoratedBox(
                          decoration: BoxDecoration(gradient: Aurora.mist),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.more_vert,
                              color: Colors.white,
                            ),
                            onSelected: (v) {
                              if (v == 'Открыть') widget.open(r);
                              if (v == 'Скрыть')
                                setState(() => l.number('hidden:$k', 1));
                              if (v == 'Просмотрено') mark();
                              if (v == 'Следующая серия') {
                                mark();
                                widget.watch(r);
                              }
                            },
                            itemBuilder: (_) => [
                              for (final action in [
                                'Открыть',
                                'Скрыть',
                                if (count > 0) 'Просмотрено',
                                if (next) 'Следующая серия',
                              ])
                                PopupMenuItem(
                                  value: action,
                                  child: Text(action),
                                ),
                            ],
                          ),
                        ),
                        if (get('new:$k') == 1)
                          Positioned(
                            left: 10,
                            top: 10,
                            child: box(
                              const Text('Новая серия', style: caption),
                              pad: 5,
                            ),
                          ),
                        const Center(
                          child: Icon(
                            Icons.play_circle_fill,
                            size: 36,
                            color: Colors.white,
                          ),
                        ),
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                titleOnly(r),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                [
                                  if (seasonNumber(r) != null)
                                    'Сезон ${seasonNumber(r)}',
                                  if (count > 0 ||
                                      l.p.containsKey(l.key('last:$k')))
                                    'Серия ${index + 1}',
                                  if (duration > pos)
                                    'Осталось ${((duration - pos) / 60).ceil()} мин',
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: caption.copyWith(color: Colors.white),
                              ),
                              if (duration > 0) ...[
                                const SizedBox(height: 7),
                                LinearProgressIndicator(
                                  minHeight: 5,
                                  borderRadius: BorderRadius.circular(6),
                                  backgroundColor: Colors.white24,
                                  value: (pos / duration).clamp(0, 1),
                                  color: ice,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
