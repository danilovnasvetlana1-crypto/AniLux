import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'catalog.dart';
import 'design.dart';
import 'library.dart';

Future<dynamic> getPublic(Uri url) async {
  final client = HttpClient()
    ..userAgent = 'AniLux/3.2 (Android)'
    ..connectionTimeout = const Duration(seconds: 8);
  try {
    final response = await (await client.getUrl(
      url,
    )).close().timeout(const Duration(seconds: 12));
    if (response.statusCode != 200)
      throw HttpException('HTTP ${response.statusCode}');
    return jsonDecode(
      await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 12)),
    );
  } finally {
    client.close(force: true);
  }
}

void storeRow(Library l, String k, Json row, {bool remove = false}) {
  final records = l.rows(k)..removeWhere((v) => v['key'] == row['key']);
  if (!remove) records.insert(0, row);
  l.list(k, records);
}

String shelfStatus(String status) =>
    status == 'Планирую' ? 'Запланировано' : status;

const animeStatuses = [
  'Смотрю',
  'Просмотрено',
  'Планирую',
  'Отложено',
  'Брошено',
  'Избранное',
];
Future<void> pickList(BuildContext c, Library l, Json row) async {
  final labels = animeStatuses;
  final key = 'shelves';
  final old = l.rows(key).where((v) => v['key'] == row['key']).firstOrNull;
  final fav = 'favorites';
  final loved = l.rows(fav).any((v) => v['key'] == row['key']);
  final choice = await showModalBottomSheet<String>(
    context: c,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final label in labels)
            ListTile(
              title: Text(shelfStatus(label)),
              trailing: (label == labels.last ? loved : old?['state'] == label)
                  ? const Icon(Icons.check, color: ice)
                  : null,
              onTap: () => Navigator.pop(ctx, label),
            ),
          if (old != null)
            ListTile(
              title: const Text('Убрать из категории'),
              onTap: () => Navigator.pop(ctx, ''),
            ),
        ],
      ),
    ),
  );
  if (choice == null) return;
  if (choice == labels.last) {
    storeRow(l, fav, row, remove: loved);
  } else {
    storeRow(l, key, {
      ...?old,
      ...row,
      'state': choice,
    }, remove: choice.isEmpty);
  }
  l.changes.value++;
}

Widget animeTile(Json row, VoidCallback tap) => ListTile(
  onTap: tap,
  leading: SizedBox(width: 42, height: 56, child: cover(row)),
  title: Text(row['title'], maxLines: 2, overflow: TextOverflow.ellipsis),
  subtitle: Text(
    [
      row['state'],
      row['format'],
      row['year'],
    ].whereType<String>().where((v) => v.isNotEmpty).join(' · '),
  ),
  trailing: const Icon(Icons.chevron_right),
);

class ShelfPage extends StatefulWidget {
  final Library lib;

  final ValueChanged<Json> open;
  const ShelfPage(this.lib, this.open, {super.key});
  @override
  State<ShelfPage> createState() => _ShelfPage();
}

class _ShelfPage extends State<ShelfPage> {
  String category = 'Все';
  bool alpha = false;
  @override
  Widget build(BuildContext context) {
    final l = widget.lib;
    final labels = animeStatuses;
    final fav = l.rows('favorites'),
        shelf = l.rows('shelves'),
        history = l.rows('history');
    final all = <String, Json>{
      for (final r in [...history, ...l.rows('saved'), ...fav, ...shelf])
        r['key']: r,
    };
    final rows =
        (category == 'Все'
                ? all.values
                : category == 'История'
                ? history
                : category == labels.last
                ? fav
                : shelf.where((r) => r['state'] == category))
            .toList();
    if (alpha) rows.sort((a, b) => a['title'].compareTo(b['title']));
    return Scaffold(
      appBar: AppBar(
        title: Text('Мои аниме'),
        actions: [
          IconButton(
            tooltip: 'Сортировать по имени',
            onPressed: () => setState(() => alpha = !alpha),
            icon: Icon(alpha ? Icons.sort_by_alpha : Icons.sort),
          ),
        ],
      ),
      body: Column(
        children: [
          Text(
            'Всего ${all.length} · В избранном ${fav.length} · В истории ${history.length}',
            style: secondaryLabel,
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final name in ['Все', ...labels, 'История'])
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: ChoiceChip(
                      label: Text(name),
                      selected: category == name,
                      onSelected: (_) => setState(() => category = name),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: rows.isEmpty
                ? const Center(child: Text('Здесь пока нет произведений'))
                : ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final r = rows[i], k = 'score${r["key"]}';
                      return Column(
                        children: [
                          animeTile(r, () => widget.open(r)),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () async {
                                  await pickList(context, l, r);
                                  if (mounted) setState(() {});
                                },
                                child: const Text('Категория'),
                              ),
                              PopupMenuButton<int>(
                                onSelected: (v) =>
                                    setState(() => l.number(k, v)),
                                itemBuilder: (_) => [
                                  for (int n = 1; n <= 10; n++)
                                    PopupMenuItem(
                                      value: n,
                                      child: FrostRating('$n / 10'),
                                    ),
                                ],
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: l.p.getInt(l.key(k)) != null
                                      ? FrostRating(l.p.getInt(l.key(k)))
                                      : const Text(
                                          'Оценить',
                                          style: TextStyle(color: ice),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
