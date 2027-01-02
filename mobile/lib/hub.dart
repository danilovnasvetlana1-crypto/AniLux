import 'work.dart';
import 'library.dart';
import 'artwork.dart';

import 'mascot.dart';
import 'bubble.dart';
import 'talk.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'account.dart';
import 'member.dart';
import 'design.dart';
import 'community.dart';
import 'player.dart';
import 'catalog.dart';

Future<dynamic> social(String action, [String arg = '']) async =>
    await db.rpc('ani_social', params: {'action': action, 'arg': arg});
void pushPage(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));

class Hub extends StatefulWidget {
  final Widget? viewing;
  final SharedPreferences prefs;
  final ValueChanged<String> select;
  final Json? last;
  final VoidCallback resume;
  final ValueChanged<Json>? detail;
  const Hub(
    this.prefs,
    this.select,
    this.last,
    this.resume, {
    this.viewing,
    this.detail,
    super.key,
  });
  @override
  State<Hub> createState() => HubState();
}

class HubState extends State<Hub> {
  String get keyName => 'wall.${member.value["id"] ?? "guest"}';
  late Future<dynamic> likes = social('count');
  Future<void> wallpaper() async {
    final key = keyName;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        maxHeight: 1200,
        imageQuality: 80,
        requestFullMetadata: false,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 1800000) throw Exception();
      await widget.prefs.setString(key, base64Encode(bytes));
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Выберите другое фото до 1,8 МБ')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = member.value, logged = m['nick'] != null;
    final raw = widget.prefs.getString(keyName);
    final wall = raw == null ? null : MemoryImage(base64Decode(raw));
    final goals = logged ? milestones(m) : [];
    final lib = libraryFor(widget.prefs, m['id']);
    final localFrame = widget.prefs.getInt(lib.key('localFrame'));
    final tint = widget.prefs.getInt(lib.key('nickTint'));
    final leads = lib
        .rows('characters')
        .where((row) => isLead(row['role']))
        .toList();
    final anime = logged ? lib.rows('favorites') : <Json>[];

    final unlocked = goals
        .where((g) => g.$2 >= g.$3)
        .map((g) => g.$1.toString())
        .toList();
    List<String> pins(String name, List<String> values, int limit) =>
        (widget.prefs.getStringList(lib.key(name)) ?? values)
            .where(values.contains)
            .take(limit)
            .toList();
    final selected = pins('pins', [
      for (final r in anime) r['key'] as String,
    ], 5);

    final awards = pins('awards', unlocked, 3);
    Future<void> customize() async {
      int? frame = localFrame, color = tint;
      final result = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, refresh) {
            Widget options(
              String name,
              Map<String, String> labels,
              List<String> chosen,
              int limit,
            ) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$name · ${chosen.length}/$limit', style: heading),
                if (labels.isEmpty) const Text('Пока нечего закрепить'),
                for (final e in labels.entries)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      e.value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    value: chosen.contains(e.key),
                    onChanged: chosen.length >= limit && !chosen.contains(e.key)
                        ? null
                        : (v) => refresh(() {
                            if (v == true) {
                              chosen.add(e.key);
                            } else {
                              chosen.remove(e.key);
                            }
                          }),
                  ),
              ],
            );
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.sizeOf(ctx).height * .78,
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        children: [
                          const Text('Моя витрина', style: heading),
                          const Text('Видна только вам на этом устройстве'),
                          banner({
                            ...m,
                            if (frame != null) 'frame': frame,
                          }, nickColor: color == null ? null : Color(color!)),
                          Wrap(
                            spacing: 6,
                            children: [
                              for (final e in const <int?, String>{
                                null: 'Рамка профиля',
                                8: 'Полярная ночь',
                                9: 'Сакура',
                              }.entries)
                                ChoiceChip(
                                  label: Text(e.value),
                                  selected: frame == e.key,
                                  onSelected: (_) =>
                                      refresh(() => frame = e.key),
                                ),
                            ],
                          ),
                          Wrap(
                            children: [
                              for (final c in const [
                                0xfff5f8ff,
                                0xff83d5ff,
                                0xffffc479,
                                0xffffa4c5,
                                0xff85ffcf,
                              ])
                                IconButton(
                                  tooltip: 'Цвет ника',
                                  onPressed: () => refresh(() => color = c),
                                  icon: Icon(
                                    (color ?? 0xfff5f8ff) == c
                                        ? Icons.check_circle
                                        : Icons.circle,
                                    color: Color(c),
                                  ),
                                ),
                            ],
                          ),
                          options(
                            'Аниме',
                            {for (final r in anime) r['key']: r['title']},
                            selected,
                            5,
                          ),

                          options(
                            'Достижения',
                            {for (final a in unlocked) a: a},
                            awards,
                            3,
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Сохранить витрину'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
      if (result != true || !mounted) return;
      final p = widget.prefs;
      await Future.wait([
        p.setStringList(lib.key('pins'), selected),

        p.setStringList(lib.key('awards'), awards),
        if (frame == null)
          p.remove(lib.key('localFrame'))
        else
          p.setInt(lib.key('localFrame'), frame!),
        if (color != null) p.setInt(lib.key('nickTint'), color!),
      ]);
      if (mounted) setState(() {});
    }

    Widget shelf(List<Json> items, List<String> ids) => SizedBox(
      height: 154,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final r in items.where((r) => ids.contains(r['key'])))
            SizedBox(
              width: 98,
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  onTap: () async {
                    widget.detail?.call(r);
                  },
                  child: Column(
                    children: [
                      SizedBox(
                        width: 88,
                        height: 118,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Artwork(r),
                        ),
                      ),
                      Text(
                        r['title'],
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    void account() => pushPage(context, const AccountPage());
    void open(String name) {
      if (!logged &&
          [
            'Зрители',
            'Кланы',
            'Чат',
            'Вместе',
            'Достижения',
            'Уровни',
            'Косметика',
          ].contains(name)) {
        account();
        return;
      }
      switch (name) {
        case 'Косметика':
          pushPage(context, Editor(m));
        case 'Зрители':
        case 'Кланы':
        case 'Чат':
          pushPage(context, SocialPage(name));
        case 'Битва':
          pushPage(context, Battle(widget.prefs));
        case 'Вместе':
          pushPage(context, RoomPage(widget.last));
        default:
          widget.select(name);
      }
    }

    return Container(
      decoration: BoxDecoration(
        image: wall == null
            ? null
            : DecorationImage(
                image: wall,
                fit: BoxFit.cover,
                colorFilter: snowDay.value
                    ? const ColorFilter.mode(
                        Color(0xe5eff8ff),
                        BlendMode.lighten,
                      )
                    : const ColorFilter.mode(
                        Color(0xc2090912),
                        BlendMode.darken,
                      ),
              ),
      ),
      child: ListView(
        key: const PageStorageKey('profile'),
        padding: EdgeInsets.fromLTRB(
          14,
          6,
          14,
          36 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Row(
            children: [
              const Expanded(child: Text('Профиль', style: heading)),
              TextButton.icon(
                onPressed: wallpaper,
                icon: const Icon(Icons.wallpaper_outlined),
                label: const Text('Обои'),
              ),
              if (wall != null)
                IconButton(
                  onPressed: () {
                    widget.prefs.remove(keyName);
                    setState(() {});
                  },
                  icon: const Icon(Icons.layers_clear_outlined),
                ),
              IconButton(
                onPressed: account,
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final e in [
                (Icons.tune, 'Настройки'),
                (Icons.favorite_outline, 'Интересы'),
                (Icons.notifications_none, 'Уведомления'),
                (Icons.emoji_events_outlined, 'Квесты'),
              ])
                ActionChip(
                  label: Text(e.$2),
                  avatar: Icon(e.$1, size: 17),
                  onPressed: () => widget.select(e.$2),
                ),
            ],
          ),
          if (logged) ...[
            banner(
              {...m, if (localFrame != null) 'frame': localFrame},
              nickColor: tint == null ? null : Color(tint),
              wall: wall,
              tap: () => open('Косметика'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => open('Косметика'),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const FittedBox(child: Text('Редактировать')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.forum_outlined, size: 17),
                    label: const FittedBox(child: Text('Друзья')),
                    onPressed: () => pushPage(
                      context,
                      const Talk(title: 'Друзья и подписки'),
                    ),
                  ),
                ),
              ],
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Моя витрина', style: heading),
              subtitle: const Text('На этом устройстве'),
              trailing: const Icon(Icons.tune),
              onTap: customize,
            ),
            if (leads.isNotEmpty)
              ExpansionTile(
                key: const PageStorageKey('profile.characters'),
                title: const Text('Любимые персонажи'),
                children: [
                  for (final row in leads)
                    ListTile(
                      title: Text(
                        row['role']['character']['russian'] ??
                            row['role']['character']['name'],
                      ),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CharacterPage(
                              row['role'],
                              lib,
                              (r) => widget.detail?.call(r),
                            ),
                          ),
                        );
                        if (mounted) setState(() {});
                      },
                    ),
                ],
              ),
            if (selected.isNotEmpty) shelf(anime, selected),

            Wrap(
              spacing: 6,
              children: [
                for (final a in awards)
                  Chip(
                    avatar: const Icon(
                      Icons.workspace_premium,
                      color: Colors.amber,
                      size: 18,
                    ),
                    label: Text(a),
                  ),
              ],
            ),
            if (m['clan'] != null)
              ListTile(
                leading: const Icon(Icons.shield),
                title: Text(m['clan']),
                subtitle: const Text('Перейти в чат клана'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    pushPage(context, SocialPage('Клан · ${m["clan"]}')),
              ),

            Wrap(
              alignment: WrapAlignment.spaceAround,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FutureBuilder(
                  future: likes,
                  builder: (_, s) => TextButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SocialPage('Зрители'),
                        ),
                      );
                      if (mounted) setState(() => likes = social('count'));
                    },
                    icon: const Icon(Icons.favorite, color: Colors.pinkAccent),
                    label: Text('${s.data ?? "–"} лайков'),
                  ),
                ),
                balance(widget.prefs.getInt('coins') ?? 0),
                TextButton(
                  onPressed: () => open('Косметика'),
                  child: const Text('Титулы'),
                ),
              ],
            ),
          ] else
            box(const AccountButton()),
          if (widget.viewing != null) widget.viewing!,
          if (widget.last != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: box(
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.play_circle_fill, size: 38),
                  title: const Text('Вернуться к просмотру'),
                  subtitle: Text(
                    widget.last!['title'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: widget.resume,
                ),
                color: purple,
                pad: 6,
              ),
            ),
          if (logged)
            box(
              ExpansionTile(
                key: const PageStorageKey('profile.achievements'),
                tilePadding: EdgeInsets.zero,
                title: const Text('Достижения', style: heading),
                subtitle: Text(
                  'Открыто ${goals.where((g) => g.$2 >= g.$3).length} из ${goals.length}',
                ),
                children: [
                  for (final g in goals)
                    ListTile(
                      leading: Icon(
                        g.$2 >= g.$3 ? Icons.emoji_events : Icons.lock_outline,
                        color: g.$2 >= g.$3 ? Colors.amber : muted,
                      ),
                      title: Text(g.$1),
                      subtitle: Text('${g.$2} / ${g.$3} ${g.$4}'),
                    ),
                ],
              ),
            ),
          for (final group in ['Сообщество', 'Прогресс', 'Моя библиотека']) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 22, 0, 12),
              child: Text(group, style: heading),
            ),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 9,
                crossAxisSpacing: 9,
                mainAxisExtent: 96,
              ),
              children: [
                for (final t in tiles)
                  if ((['Вместе', 'Кланы', 'Чат', 'Зрители'].contains(t.$2)
                          ? 'Сообщество'
                          : [
                              'История',
                              'Моя коллекция',
                              'Косметика',
                            ].contains(t.$2)
                          ? 'Моя библиотека'
                          : 'Прогресс') ==
                      group)
                    box(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(t.$1, color: accentInk),
                          Flexible(
                            child: Text(
                              t.$2,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      pad: 12,
                      tap: () => open(t.$2),
                      color: snowDay.value ? panel : const Color(0xec1c192c),
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class SocialPage extends StatefulWidget {
  final String title;
  final int? thread;
  const SocialPage(this.title, {this.thread, super.key});
  @override
  State<SocialPage> createState() => _SocialPage();
}

class _SocialPage extends State<SocialPage> {
  final input = TextEditingController();
  List rows = [];
  bool busy = false;
  String error = '';
  Timer? timer;
  String get mode => switch (widget.title) {
    'Чат' => 'chat',
    'Лента' || 'Обсуждение' => 'feed',
    'Кланы' => 'clans',
    'Зрители' => 'people',
    _ => 'team',
  };
  bool get live => mode == 'chat' || mode == 'feed';
  bool get chat => live || mode == 'team';
  StreamSubscription? signal;
  bool pending = false;
  void update() {
    if (!mounted) return;
    if (busy) {
      pending = true;
    } else {
      load();
    }
  }

  @override
  void initState() {
    super.initState();
    load();
    if (live)
      signal = db
          .from('ani_signal')
          .stream(primaryKey: ['id'])
          .listen((_) => update(), onError: (_) {});
    if (chat)
      timer = Timer.periodic(Duration(seconds: live ? 45 : 6), (_) => load());
  }

  @override
  void dispose() {
    signal?.cancel();
    timer?.cancel();
    input.dispose();
    super.dispose();
  }

  Future<void> load([String? action, String arg = '', int? target]) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final data = live
          ? await db
                .rpc(
                  'ani_stream',
                  params: {
                    'feed': mode == 'feed',
                    'thread': widget.thread,
                    'msg': arg,
                    'target': target,
                    'kind_in': action ?? '',
                  },
                )
                .timeout(const Duration(seconds: 12))
          : await social(action ?? mode, arg);

      if (!mounted) return;
      rows = action == 'like' && input.text.trim() == arg
          ? await social('find', arg)
          : data;
      error = '';
      if (arg.isNotEmpty && chat && input.text.trim() == arg) input.clear();
    } catch (_) {
      error = 'Не удалось выполнить запрос. Попробуйте ещё раз.';
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (pending) {
          pending = false;
          scheduleMicrotask(update);
        }
      }
    }
  }

  Future<void> join(String? clan) async {
    if (member.value['clan'] != null) {
      final agreed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(clan == null ? 'Выйти из клана?' : 'Сменить клан?'),
          content: Text(
            clan == null
                ? 'Доступ к чату клана закроется.'
                : 'Вы покинете текущий клан и вступите в «$clan».',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Подтвердить'),
            ),
          ],
        ),
      );
      if (agreed != true || !mounted) return;
    }
    try {
      member.value = await db
          .from('ani_members')
          .update({'clan': clan})
          .eq('id', member.value['id'])
          .select()
          .single();
      input.clear();
      if (mounted) load();
    } catch (_) {
      if (mounted) setState(() => error = 'Название от 2 до 28 символов');
    }
  }

  @override
  Widget build(BuildContext context) {
    final clan = member.value['clan'];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (live && widget.thread == null)
            TextButton(
              onPressed: () => pushPage(
                context,
                SocialPage(mode == 'feed' ? 'Чат' : 'Лента'),
              ),
              child: Text(mode == 'feed' ? 'Чат' : 'Лента'),
            ),
          IconButton(onPressed: () => load(), icon: const Icon(Icons.refresh)),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (mode == 'people')
              TextButton.icon(
                icon: const Icon(Icons.people_outline),
                onPressed: () =>
                    pushPage(context, const Talk(title: 'Друзья и подписки')),
                label: const Text('Друзья и сообщения'),
              ),
            if (mode == 'clans' && clan != null)
              ListTile(
                title: Text(clan),
                subtitle: const Text('Открыть чат клана'),
                onTap: () => pushPage(context, SocialPage('Клан · $clan')),
                trailing: TextButton(
                  onPressed: () => join(null),
                  child: const Text('Выйти'),
                ),
              ),
            if (mode == 'clans' && clan != null)
              TextButton.icon(
                onPressed: () => pushPage(context, const Roster()),
                icon: const Icon(Icons.groups_rounded),
                label: const Text('Состав и рейтинг клана'),
              ),
            if (chat)
              Text(
                'Ник и @юзернейм видны в чате. Не публикуйте личные данные.',
                style: secondaryLabel,
              ),
            if (error.isNotEmpty) Text(error),
            Expanded(
              child: rows.isEmpty
                  ? busy
                        ? const Center(child: LuxPet(walking: true))
                        : Notice(
                            'empty_search',
                            chat
                                ? 'Начните разговор'
                                : mode == 'clans'
                                ? 'Создайте первый открытый клан'
                                : 'Нет открытых профилей',
                          )
                  : ListView.builder(
                      reverse: chat && mode != 'feed',
                      padding: const EdgeInsets.all(14),
                      itemCount: rows.length,
                      itemBuilder: (_, i) {
                        final r = rows[i];
                        if (chat) {
                          final bubble = Bubble(r, input, () async {
                            await interact(context, r, message: true);
                            if (mounted) load();
                          }, limit: 360);
                          if (!live) return bubble;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              bubble,
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () => load('heart', '', r['id']),
                                    icon: Icon(
                                      r['liked'] == true
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      size: 17,
                                    ),
                                    label: Text('${r["hearts"]}'),
                                  ),
                                  if (mode == 'feed' && widget.thread == null)
                                    TextButton.icon(
                                      onPressed: () => pushPage(
                                        context,
                                        SocialPage(
                                          'Обсуждение',
                                          thread: r['id'],
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.chat_bubble_outline,
                                        size: 16,
                                      ),
                                      label: Text('${r["replies"]}'),
                                    ),
                                  PopupMenuButton<String>(
                                    onSelected: (v) => load(v, '', r['id']),
                                    itemBuilder: (_) => [
                                      if (r['mine'] != true)
                                        const PopupMenuItem(
                                          value: 'flag',
                                          child: Text('Пожаловаться и скрыть'),
                                        ),
                                      if (r['mine'] == true ||
                                          db
                                                  .auth
                                                  .currentUser
                                                  ?.appMetadata['ani_moderator'] ==
                                              true)
                                        const PopupMenuItem(
                                          value: 'hide',
                                          child: Text('Скрыть для всех'),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          );
                        }
                        if (mode == 'clans')
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: i < 3
                                  ? const Color(0xff71314b)
                                  : panel,
                              child: Text('${i + 1}'),
                            ),
                            title: Text(r['clan']),
                            subtitle: Text('${r["size"]} чел. · ${r["xp"]} XP'),
                            trailing: TextButton(
                              onPressed: clan == r['clan']
                                  ? null
                                  : () => join(r['clan']),
                              child: Text(
                                clan == r['clan'] ? 'Ваш клан' : 'Вступить',
                              ),
                            ),
                          );
                        return Column(
                          children: [
                            banner(r),
                            if (!r['mine'])
                              TextButton(
                                onPressed: () async {
                                  await interact(context, r);
                                  if (mounted) load();
                                },
                                child: const Text('Подписаться · Ещё'),
                              ),
                            TextButton.icon(
                              onPressed: r['mine'] || busy
                                  ? null
                                  : () => load('like', '${r["place"]}'),
                              icon: Icon(
                                r['liked']
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: Colors.pinkAccent,
                              ),
                              label: Text('${r["likes"]} лайков'),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: input,
                maxLength: chat
                    ? 360
                    : mode == 'clans'
                    ? 28
                    : 25,
                decoration: InputDecoration(
                  hintText: chat
                      ? mode == 'feed'
                            ? (widget.thread == null
                                  ? 'Новая публикация'
                                  : 'Комментарий')
                            : 'Сообщение'
                      : mode == 'clans'
                      ? 'Создать или вступить по имени'
                      : '@юзернейм, ник или номер',
                  suffixIcon: IconButton(
                    onPressed: busy
                        ? null
                        : () {
                            final arg = input.text.trim();
                            if (arg.isEmpty) return;
                            if (mode == 'clans') {
                              join(arg);
                            } else {
                              load(chat ? mode : 'find', arg);
                            }
                          },
                    icon: Icon(
                      chat
                          ? Icons.send
                          : mode == 'clans'
                          ? Icons.add
                          : Icons.search,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Battle extends StatefulWidget {
  final SharedPreferences prefs;
  const Battle(this.prefs, {super.key});
  @override
  State<Battle> createState() => _Battle();
}

class _Battle extends State<Battle> {
  final questions = [
    ('Кто ищет Ван-Пис?', 'Луффи', 'Ичиго'),
    ('Кто напарник Пикачу?', 'Эш', 'Наруто'),
    ('Кто управляет огнём в семье Тодороки наряду со льдом?', 'Сёто', 'Деку'),
    ('Кто брат Нэдзуко?', 'Тандзиро', 'Иноскэ'),
    ('Кто носит соломенную шляпу?', 'Луффи', 'Зоро'),
    ('Где вырос Наруто?', 'Коноха', 'Суна'),
  ]..shuffle();
  int i = 0, score = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Битва знаний')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Верно  $score / ${questions.length}   ·   Рекорд  ${widget.prefs.getInt("bestQuiz") ?? 0}',
        ),
        const SizedBox(height: 32),
        if (i == questions.length)
          FilledButton(
            onPressed: () => setState(() {
              i = 0;
              score = 0;
              questions.shuffle();
            }),
            child: const Text('Играть снова'),
          )
        else ...[
          Text(questions[i].$1, style: heading),
          const SizedBox(height: 24),
          for (final option in ([questions[i].$2, questions[i].$3]..shuffle()))
            OutlinedButton(
              onPressed: () => setState(() {
                if (option == questions[i].$2) score++;
                i++;
                if (score > (widget.prefs.getInt('bestQuiz') ?? 0))
                  widget.prefs.setInt('bestQuiz', score);
              }),
              child: Text(option),
            ),
        ],
      ],
    ),
  );
}

class RoomPage extends StatefulWidget {
  final Json? item;
  const RoomPage(this.item, {super.key});
  @override
  State<RoomPage> createState() => _RoomPage();
}

class _RoomPage extends State<RoomPage> {
  final code = TextEditingController();
  final query = TextEditingController();
  Json? selected;
  late List<Json> results = [if (widget.item != null) widget.item!];
  Release? release;
  int episode = 0;
  bool busy = false;
  String error = '';
  late Future<List<Json>> rooms = loadRooms();

  @override
  void initState() {
    super.initState();
    member.addListener(accountChanged);
  }

  void accountChanged() {
    if (mounted) setState(() => rooms = loadRooms());
  }

  Future<List<Json>> loadRooms() async {
    if (db.auth.currentUser == null) return [];
    return await db
        .from('ani_rooms')
        .select('code,anime,ep,created')
        .gt(
          'created',
          DateTime.now()
              .toUtc()
              .subtract(const Duration(hours: 6))
              .toIso8601String(),
        )
        .order('created', ascending: false);
  }

  @override
  void dispose() {
    member.removeListener(accountChanged);
    code.dispose();
    query.dispose();
    super.dispose();
  }

  Future<void> action(Future<void> Function() work, String fallback) async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await work();
    } catch (_) {
      if (mounted) error = fallback;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> choose(Json item) => action(() async {
    final resolved = await resolveRelease(item);
    if (!mounted) return;
    selected = item;
    release = resolved;
    episode = 0;
    if (resolved == null) error = 'Для этого аниме нет доступных серий.';
  }, 'Не удалось загрузить серии.');

  Future<void> create() => action(() async {
    final picked = release!;
    final row = await db
        .from('ani_rooms')
        .insert({'anime': picked.item['key']})
        .select('code')
        .single();
    final token = row['code'] as String;
    try {
      if (episode != 0)
        await db.from('ani_rooms').update({'ep': episode}).eq('code', token);
    } catch (_) {
      await db.from('ani_rooms').delete().eq('code', token);
      rethrow;
    }
    if (!mounted) return;
    setState(() => rooms = loadRooms());
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Комната создана'),
        content: SelectableText(token),
        actions: [
          TextButton(
            onPressed: () => invite(ctx, token),
            child: const Text('Пригласить'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Готово'),
          ),
        ],
      ),
    );
  }, 'Не удалось создать комнату.');

  Future<void> invite(BuildContext context, String token) async {
    await Clipboard.setData(
      ClipboardData(text: 'Присоединяйся ко мне в AniLux. Код комнаты: $token'),
    );
    if (context.mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Приглашение скопировано')));
  }

  Future<void> join(String token, {bool host = false}) => action(() async {
    final data = await db.rpc('ani_room', params: {'token': token});
    if (data == null) throw StateError('Expired room');
    final anime = data['anime'] as String;
    final item =
        await byReleaseKey(anime) ??
        {
          'key': anime,
          'title': 'Совместный просмотр',
          'source': anime.startsWith('vost:') ? 'AnimeVost' : 'AniLibria',
        };
    if (!playable(item)) throw StateError('Missing release');
    final list = await episodes(item).timeout(const Duration(seconds: 20));
    if (list.isEmpty) throw StateError('No episodes');
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Player(
          item,
          list,
          room: token,
          host: host,
          initialEpisode: data['ep'] as int?,
        ),
      ),
    );
    if (host) await db.from('ani_rooms').delete().eq('code', token);
    if (mounted && host) rooms = loadRooms();
  }, 'Проверьте код комнаты и доступность серий.');

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Смотреть вместе')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        if (db.auth.currentUser == null) ...[
          const Text('Войдите, чтобы создавать комнаты и смотреть вместе.'),
          const AccountButton(),
        ] else ...[
          const Text('Создать комнату', style: heading),
          TextField(
            controller: query,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) {
              if (!busy) search();
            },
            decoration: InputDecoration(
              labelText: 'Название аниме',
              suffixIcon: IconButton(
                onPressed: busy ? null : search,
                icon: const Icon(Icons.search),
                tooltip: 'Найти аниме',
              ),
            ),
          ),
          for (final row in results.take(8))
            ListTile(
              title: Text(titleOnly(row)),
              subtitle: Text(row['year']?.toString() ?? ''),
              selected: selected?['key'] == row['key'],
              onTap: busy ? null : () => choose(row),
            ),
          if (release case final picked?) ...[
            Text(titleOnly(picked.item), style: heading),
            DropdownButton<int>(
              value: episode,
              isExpanded: true,
              items: [
                for (final (i, part) in picked.parts.indexed)
                  DropdownMenuItem(
                    value: i,
                    child: Text(part.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: busy ? null : (i) => setState(() => episode = i!),
            ),
            FilledButton(
              onPressed: busy ? null : create,
              child: const Text('Создать комнату'),
            ),
          ],
          const Divider(height: 32),
          const Text('Войти по коду', style: heading),
          TextField(
            controller: code,
            decoration: const InputDecoration(labelText: 'Код друга'),
            autocorrect: false,
          ),
          OutlinedButton(
            onPressed: busy ? null : () => join(code.text.trim()),
            child: const Text('Войти по коду'),
          ),
          if (busy) const LinearProgressIndicator(),
          if (error.isNotEmpty)
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FutureBuilder<List<Json>>(
            future: rooms,
            builder: (_, snapshot) {
              if (snapshot.hasError)
                return TextButton(
                  onPressed: () => setState(() => rooms = loadRooms()),
                  child: const Text('Повторить загрузку комнат'),
                );
              final active = snapshot.data ?? [];
              if (active.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 32),
                  const Text('Мои комнаты', style: heading),
                  for (final row in active)
                    ListTile(
                      title: Text('Серия ${(row["ep"] as int? ?? 0) + 1}'),
                      subtitle: SelectableText(row['code'] as String),
                      onTap: busy ? null : () => join(row['code'], host: true),
                      trailing: IconButton(
                        onPressed: () => invite(context, row['code']),
                        icon: const Icon(Icons.person_add_alt),
                        tooltip: 'Пригласить',
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    ),
  );

  Future<void> search() async {
    final term = query.text.trim();
    if (term.isEmpty) return;
    await action(() async {
      results = await fetch(
        Source.shiki,
        term,
        1,
      ).timeout(const Duration(seconds: 15));
      if (results.isEmpty) error = 'Аниме не найдено.';
    }, 'Не удалось выполнить поиск.');
  }
}

class Roster extends StatefulWidget {
  const Roster({super.key});
  @override
  State<Roster> createState() => _Roster();
}

class _Roster extends State<Roster> {
  late Future<dynamic> result = social('roster');
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(member.value['clan'] ?? 'Клан'),
      actions: [
        IconButton(
          icon: const Icon(Icons.copy_rounded),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: member.value['clan'] ?? ''));
            feedbackMessage(context, 'Название скопировано');
          },
        ),
      ],
    ),
    body: FutureBuilder(
      future: result,
      builder: (_, s) {
        if (s.hasError)
          return Center(
            child: TextButton(
              onPressed: () => setState(() => result = social('roster')),
              child: const Text('Повторить'),
            ),
          );
        if (!s.hasData) return const Center(child: LuxPet(walking: true));
        final List rows = s.data;
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Text('Рейтинг участников', style: heading),
            Text(
              'Здесь видны открытые профили и ваш результат.',
              style: secondaryLabel,
            ),
            for (final (i, r) in rows.indexed)
              ListTile(
                leading: monogram(r),
                title: Text('${i + 1}. ${r["nick"]}'),
                subtitle: Text(tag(r)),
                trailing: Text(
                  '${r["xp"]} XP',
                  style: const TextStyle(color: lilac),
                ),
              ),
          ],
        );
      },
    ),
  );
}
