import 'package:flutter/material.dart';
import 'member.dart';
import 'design.dart';
import 'mascot.dart';

String watchTime(int minutes) => '${minutes ~/ 60} ч ${minutes % 60} мин';

class WatchTop extends StatefulWidget {
  const WatchTop({super.key});
  @override
  State<WatchTop> createState() => _WatchTop();
}

class _WatchTop extends State<WatchTop> {
  Future<List> load() async =>
      await db.rpc('ani_watch_top').timeout(const Duration(seconds: 12));
  late Future<List> top = load();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 24, 14, 8),
    child: box(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events_rounded, color: gold),
              const SizedBox(width: 9),
              const Expanded(child: Text('Топ зрителей', style: heading)),
              IconButton(
                tooltip: 'Обновить рейтинг',
                onPressed: () => setState(() => top = load()),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          Text(
            'За всё время · открытые профили${member.value["id"] == null ? "\nВойдите, чтобы видеть имена" : ""}',
            style: caption,
          ),
          FutureBuilder<List>(
            future: top,
            builder: (_, s) {
              if (s.hasError)
                return TextButton(
                  onPressed: () => setState(() => top = load()),
                  child: const Text('Не удалось загрузить · Повторить'),
                );
              if (!s.hasData)
                return const Center(child: LuxPet(walking: true, size: 90));
              final rows = s.requireData;
              if (rows.isEmpty)
                return const Notice('empty_list', 'Пока нет результатов');
              return Column(
                children: [
                  for (final (index, row) in rows.indexed)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: CircleAvatar(
                        radius: 17,
                        backgroundColor: index < 3
                            ? [
                                gold,
                                const Color(0xffbcd5f0),
                                const Color(0xffee9964),
                              ][index]
                            : const Color(0xff283358),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: index < 3 ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      title: Text(
                        row['nick'] ?? 'Зритель',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: row['mine']
                              ? const Color(0xff8fceff)
                              : Colors.white,
                        ),
                      ),
                      subtitle: row['handle'] == null
                          ? null
                          : Text(
                              '@${row["handle"]}',
                              style: caption,
                              overflow: TextOverflow.ellipsis,
                            ),
                      trailing: Text(
                        watchTime(row['minutes']),
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'Mono',
                          color: Color(0xffa1d6ff),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      color: const Color(0xff101a32),
      radius: 24,
    ),
  );
}
