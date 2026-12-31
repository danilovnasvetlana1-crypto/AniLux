import 'design.dart' show Notice;
import 'mascot.dart';
import 'bubble.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'member.dart';

Future<dynamic> talk(
  String op, {
  int? person,
  String anime = '',
  String msg = '',
  int? rating,
}) async => await db.rpc(
  'ani_talk',
  params: {
    'op': op,
    'person': person,
    'anime': anime,
    'msg': msg,
    'rating': rating,
  },
);
void feedbackMessage(BuildContext c, String s) {
  if (c.mounted)
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(s)));
}

Future<void> rateOnline(BuildContext c, String key, int n) async {
  try {
    await talk('anime', anime: key, rating: n);
  } catch (_) {
    if (c.mounted)
      feedbackMessage(c, 'В общий рейтинг оценка не попала. Повторите позже.');
  }
}

Future<void> interact(
  BuildContext c,
  Member row, {
  bool message = false,
}) async {
  final op = await showModalBottomSheet<String>(
    context: c,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final option in [
            if (!message) ('follow', 'Подписаться'),
            ('block', 'Заблокировать'),
            ('report', 'Пожаловаться'),
          ])
            ListTile(
              title: Text(option.$2),
              onTap: () => Navigator.pop(ctx, option.$1),
            ),
        ],
      ),
    ),
  );
  if (op == null || !c.mounted) return;
  String reason = '';
  if (op == 'report') {
    final result = await showDialog<String>(
      context: c,
      builder: (ctx) => SimpleDialog(
        title: const Text('Причина жалобы'),
        children: [
          for (final text in [
            'Спам',
            'Оскорбления',
            'Опасный контент',
            'Другое',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, text),
              child: Text(text),
            ),
        ],
      ),
    );
    if (result == null) return;
    reason = '$result · ${row["id"] ?? "профиль"} · ${row["body"] ?? ""}';
  }
  try {
    await talk(
      op,
      person: row['place'],
      msg: reason.characters.take(450).toString(),
    );
    if (c.mounted)
      feedbackMessage(
        c,
        op == 'report'
            ? 'Жалоба отправлена'
            : op == 'block'
            ? 'Пользователь заблокирован'
            : 'Подписка оформлена',
      );
  } catch (_) {
    if (c.mounted) feedbackMessage(c, 'Действие недоступно');
  }
}

class Talk extends StatefulWidget {
  final String title, anime;
  final int? person;
  const Talk({super.key, required this.title, this.anime = '', this.person});
  @override
  State<Talk> createState() => _Talk();
}

class _Talk extends State<Talk> {
  final input = TextEditingController();
  bool loading = false;
  int filter = 0;
  List rows = [];
  String status = '';
  Timer? timer;
  Widget friends() {
    final filtered = rows.where((r) {
      final friend = r['kind'] == 'follow' && r['follows'];
      return switch (filter) {
        1 => friend,
        2 => r['kind'] == null,
        3 => r['kind'] == 'follow' && !friend,
        4 => r['kind'] == 'block',
        _ => r['kind'] != 'block',
      };
    }).toList();
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final (i, label) in [
                'Все',
                'Друзья',
                'Подписчики',
                'Подписки',
                'Блокировки',
              ].indexed)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: i == filter,
                    onSelected: (_) => setState(() => filter = i),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Notice('empty_list', 'Здесь пока пусто')
              : ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final r = filtered[i];
                    final blocked = r['kind'] == 'block',
                        friend = r['kind'] == 'follow' && r['follows'];
                    return ListTile(
                      leading: Badge(
                        isLabelVisible: (r['unread'] ?? 0) > 0,
                        label: Text('${r["unread"]}'),
                        child: monogram(r),
                      ),
                      title: Text(r['nick'], overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                        '${tag(r)}\n${blocked
                            ? "Заблокирован"
                            : friend
                            ? r["preview"] ?? "Начать диалог"
                            : r["follows"]
                            ? "Подписчик"
                            : "Подписка"}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: true,
                      onTap: friend
                          ? () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      Talk(title: tag(r), person: r['place']),
                                ),
                              );
                              if (mounted) load();
                            }
                          : null,
                      trailing: TextButton(
                        onPressed: () async {
                          try {
                            await talk(
                              r['kind'] == null ? 'follow' : 'remove',
                              person: r['place'],
                            );
                            if (mounted) load();
                          } catch (_) {
                            if (mounted)
                              feedbackMessage(context, 'Действие недоступно');
                          }
                        },
                        child: Text(
                          blocked
                              ? 'Вернуть'
                              : r['kind'] == null
                              ? 'Взаимно'
                              : 'Отписаться',
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  bool get links => widget.person == null && widget.anime.isEmpty;
  @override
  void initState() {
    super.initState();
    load();
    if (widget.person != null || links)
      timer = Timer.periodic(const Duration(seconds: 6), (_) => load());
  }

  @override
  void dispose() {
    input.dispose();
    timer?.cancel();
    super.dispose();
  }

  Future<void> load({bool send = false}) async {
    if (loading) return;
    final draft = input.text;
    setState(() => loading = true);
    try {
      final data = await talk(
        links
            ? 'links'
            : widget.person == null
            ? 'anime'
            : 'dm',
        person: widget.person,
        anime: widget.anime,
        msg: send ? input.text.trim() : '',
      );
      if (!mounted) return;
      rows = links ? data : data['rows'];
      if (send && input.text == draft) input.clear();
      status = links
          ? 'Взаимная подписка открывает личные сообщения'
          : widget.person == null
          ? 'Рейтинг  ${data["avg"] ?? "—"} / 10    ·    Ваш  ${data["own"] ?? "—"}'
          : 'Только для друзей';
    } catch (_) {
      status = 'Не удалось обновить. Проверьте сеть и права доступа.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title),
      actions: [
        IconButton(onPressed: () => load(), icon: const Icon(Icons.refresh)),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(padding: const EdgeInsets.all(12), child: Text(status)),
          Expanded(
            child: links && rows.isNotEmpty
                ? friends()
                : rows.isEmpty
                ? loading
                      ? const Center(child: LuxPet(walking: true))
                      : Notice(
                          'empty_list',
                          links
                              ? 'Найдите друзей в разделе «Зрители»'
                              : 'Сообщений пока нет',
                        )
                : ListView.builder(
                    reverse: !links,
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final r = rows[i];
                      return Bubble(r, input, () async {
                        await interact(context, r, message: true);
                        if (mounted) load();
                      });
                    },
                  ),
          ),
          if (!links)
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: input,
                maxLength: 400,
                enabled: !loading || widget.person != null,
                decoration: InputDecoration(
                  hintText: widget.person == null
                      ? 'Публичный отзыв'
                      : 'Сообщение',
                  suffixIcon: IconButton(
                    onPressed: loading
                        ? null
                        : () {
                            if (input.text.trim().isNotEmpty) load(send: true);
                          },
                    icon: const Icon(Icons.send),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
