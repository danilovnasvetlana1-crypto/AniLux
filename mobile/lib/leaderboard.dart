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
  int revision = 0;
  Future<List> load() async {
    final token = ++revision;
    final List rows = await db
        .rpc('ani_watch_top')
        .timeout(const Duration(seconds: 12));
    if (mounted && token == revision && member.value['id'] != null)
      enrich(rows, token);
    return rows;
  }

  Future<void> enrich(List rows, int token) async {
    final user = member.value['id'];
    for (final row in rows) {
      if (row['mine'] == true) row['avatar'] = member.value['avatar'];
    }
    for (final row in rows) {
      if (!mounted || token != revision || member.value['id'] != user) return;
      final handle = row['handle'];
      if (row['mine'] == true) continue;
      if (handle is! String || handle.isEmpty || row['avatar'] != null)
        continue;
      try {
        final List profiles = await db
            .rpc('ani_social', params: {'action': 'find', 'arg': '@$handle'})
            .timeout(const Duration(seconds: 6));
        if (!mounted || token != revision || member.value['id'] != user) return;
        for (final profile in profiles) {
          if (profile['handle'] == handle &&
              profile['nick'] == row['nick'] &&
              profile['avatar'] is String) {
            setState(() => row['avatar'] = profile['avatar']);
            break;
          }
        }
      } catch (_) {
        continue;
      }
    }
  }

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
            style: secondaryLabel,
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
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 34,
                            child: index < 3
                                ? Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Icon(
                                        Icons.workspace_premium_rounded,
                                        size: 34,
                                        color: const [
                                          gold,
                                          Color(0xffbcd5f0),
                                          Color(0xffee9964),
                                        ][index],
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 7,
                                        ),
                                        child: Text(
                                          '${index + 1}',
                                          style: const TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    '${index + 1}',
                                    textAlign: TextAlign.center,
                                  ),
                          ),
                          const SizedBox(width: 5),
                          if (row['avatar'] is String) ...[
                            face(row['avatar'], 38),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (row['nick'] != null)
                                  Text(
                                    row['nick'],
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: row['mine'] == true
                                          ? accentInk
                                          : null,
                                    ),
                                  ),
                                if (row['handle'] != null)
                                  Text(
                                    '@${row["handle"]}',
                                    style: secondaryLabel,
                                  ),
                                Text(
                                  watchTime(row['minutes']),
                                  style: TextStyle(
                                    color: accentInk,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      color: snowDay.value ? Colors.white : const Color(0xff101a32),
      radius: 24,
    ),
  );
}
