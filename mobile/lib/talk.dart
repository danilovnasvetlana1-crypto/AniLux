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
  List rows = [];
  String status = '';
  Timer? timer;
  bool get links => widget.person == null && widget.anime.isEmpty;
  @override
  void initState() {
    super.initState();
    load();
    if (widget.person != null)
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
      if (send) input.clear();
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
          if (loading) const LinearProgressIndicator(),
          Padding(padding: const EdgeInsets.all(12), child: Text(status)),
          Expanded(
            child: rows.isEmpty
                ? Center(
                    child: Text(
                      links
                          ? 'Найдите друзей в разделе «Зрители»'
                          : 'Сообщений пока нет',
                    ),
                  )
                : ListView.builder(
                    reverse: !links,
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final r = rows[i];
                      if (links) {
                        final blocked = r['kind'] == 'block',
                            friend = r['kind'] == 'follow' && r['follows'];
                        return ListTile(
                          title: Text('${r["nick"]} · №${r["place"]}'),
                          subtitle: Text(
                            blocked
                                ? 'Заблокирован'
                                : friend
                                ? 'Друг · написать'
                                : r['follows']
                                ? 'Подписчик'
                                : 'Подписка',
                          ),
                          onTap: friend
                              ? () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => Talk(
                                      title: r['nick'],
                                      person: r['place'],
                                    ),
                                  ),
                                )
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
                                if (context.mounted)
                                  feedbackMessage(
                                    context,
                                    'Действие недоступно',
                                  );
                              }
                            },
                            child: Text(
                              blocked
                                  ? 'Разблокировать'
                                  : r['kind'] == null
                                  ? 'Взаимно'
                                  : 'Отписаться',
                            ),
                          ),
                        );
                      }
                      return ListTile(
                        title: Text('${r["nick"]} · №${r["place"]}'),
                        subtitle: Text(r['body']),
                        trailing: r['mine']
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.more_vert),
                                onPressed: () async {
                                  await interact(context, r, message: true);
                                  if (mounted) load();
                                },
                              ),
                      );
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
