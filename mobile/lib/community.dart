import 'member.dart';
import 'library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'design.dart';

String today() => DateTime.now().toIso8601String().split('T').first;
Widget balance(int n) => box(
  Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SvgPicture.asset('assets/coin.svg', width: 18, height: 18),
      const SizedBox(width: 10),
      Text('$n', style: const TextStyle(fontFamily: 'Mono')),
    ],
  ),
  pad: 9,
  radius: 11,
  color: Colors.white.withAlpha(12),
);
void unavailable(BuildContext ctx, String title) => showDialog(
  context: ctx,
  builder: (c) => AlertDialog(
    title: Text(title),
    content: const Text('Этот раздел пока недоступен в AniLux.'),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(c),
        child: const Text('Закрыть'),
      ),
    ],
  ),
);
const tiles = [
  (Icons.people_outline, 'Вместе'),
  (Icons.shield_outlined, 'Кланы'),
  (Icons.favorite_outline, 'Зрители'),
  (Icons.chat_bubble_outline, 'Чат'),
  (Icons.book_outlined, 'Боевой пропуск'),
  (Icons.event_available, 'Ежедневный вход'),
  (Icons.emoji_events_outlined, 'Достижения'),
  (Icons.trending_up, 'Уровни'),

  (Icons.video_library_outlined, 'Моя коллекция'),
  (Icons.bolt, 'Битва'),
  (Icons.palette_outlined, 'Косметика'),
  (Icons.history, 'История'),
];

class Quests extends StatefulWidget {
  final SharedPreferences prefs;
  final bool pass;
  const Quests(this.prefs, this.pass, {super.key});
  @override
  State<Quests> createState() => _Quests();
}

class _Quests extends State<Quests> {
  late bool pass = widget.pass;
  @override
  Widget build(BuildContext context) {
    final p = widget.prefs;
    final lib = libraryFor(p, member.value['id']);
    final genres = lib
        .rows('history')
        .expand((r) => (r['genres'] as List?) ?? [])
        .toSet();
    final books = lib.rows('reading');
    final pages = books.fold<int>(
      0,
      (sum, r) => sum + (p.getInt(lib.key('page:${r["key"]}')) ?? 0) + 1,
    );
    final days = p.getStringList('visits') ?? [];
    final completed = [
      'search',
      'list',
      'play',
    ].where((k) => p.getString(k) == today()).length;
    final month = days
        .where((d) => d.startsWith(today().substring(0, 7)))
        .length;
    final now = DateTime.now();
    final length = DateTime(now.year, now.month + 1, 0).day;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        box(
          Row(
            children: [
              for (final flag in [false, true])
                Expanded(
                  child: box(
                    Center(
                      child: Text(
                        flag ? 'Боевой пропуск' : 'Ежедневные',
                        style: TextStyle(
                          color: flag == pass ? Colors.white : muted,
                        ),
                      ),
                    ),
                    color: flag == pass ? purple : Colors.transparent,
                    pad: 8,
                    radius: 9,
                    tap: () => setState(() => pass = flag),
                  ),
                ),
            ],
          ),
          pad: 4,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            box(
              Icon(
                pass ? Icons.book_outlined : Icons.receipt_long_outlined,
                color: purple,
              ),
              pad: 9,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                pass ? 'Боевой пропуск' : 'Ежедневные квесты',
                style: heading,
              ),
            ),
            balance(p.getInt('coins') ?? 0),
          ],
        ),
        const SizedBox(height: 8),
        if (!pass)
          StreamBuilder<int>(
            stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
            builder: (_, s) {
              final n = DateTime.now();
              return Text(
                'Сброс через ${DateTime(n.year, n.month, n.day + 1).difference(n).toString().split(".").first}',
                style: caption,
                textAlign: TextAlign.center,
              );
            },
          ),
        const SizedBox(height: 18),
        if (!pass)
          Container(
            padding: const EdgeInsets.all(15),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: Aurora.aurora,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Личные открытия', style: heading),
                Text(
                  'В истории чтения ${books.length} · Страниц по позиции $pages',
                  style: caption,
                ),
                for (final goal in {
                  'Первый просмотр': lib.rows('history').isNotEmpty,
                  'Знакомство с мангой': books.isNotEmpty,
                  'Моя подборка': lib.rows('saved').length >= 3,
                  'Три жанра': genres.length >= 3,
                }.entries)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      goal.value ? Icons.verified : Icons.circle_outlined,
                      color: goal.value ? ice : muted,
                    ),
                    title: Text(goal.key),
                  ),
              ],
            ),
          ),
        if (pass) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset('assets/season2-hero.webp'),
          ),
          const SizedBox(height: 16),
          box(
            Text(
              'Квесты на устройстве   ·   ${p.getInt("xp") ?? 0} XP',
              style: heading,
            ),
          ),
          for (final n in [10, 30, 60, 100, 150, 200, 300, 500, 1000])
            ListTile(
              title: Text('$n XP · +20 AniMON'),
              trailing: FilledButton(
                onPressed:
                    (p.getInt('xp') ?? 0) < n || p.containsKey('reward$n')
                    ? null
                    : () {
                        setState(() {
                          p.setBool('reward$n', true);
                          p.setInt('coins', (p.getInt('coins') ?? 0) + 20);
                        });
                      },
                child: Text(p.containsKey('reward$n') ? 'Получено' : 'Забрать'),
              ),
            ),
        ] else ...[
          box(
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xff342061),
                  child: Icon(
                    Icons.local_fire_department_outlined,
                    color: lilac,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'СЕРИЯ КВЕСТОВ',
                        style: caption.copyWith(color: lilac, letterSpacing: 2),
                      ),
                      Text(
                        completed == 3
                            ? 'Все задания выполнены'
                            : 'Разожги свою серию',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Задания дня  ·  $completed из 3',
                        style: const TextStyle(color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            color: const Color(0xff110e20),
            pad: 18,
          ),
          const SizedBox(height: 12),
          box(
            Column(
              children: [
                for (final t in [
                  ('search', 'Найти аниме'),
                  ('list', 'Добавить в список'),
                  ('play', 'Открыть серию'),
                ])
                  Padding(
                    padding: const EdgeInsets.all(5),
                    child: Row(
                      children: [
                        Icon(
                          p.getString(t.$1) == today()
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                          color: lilac,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(t.$2)),
                        const Text('+10 XP', style: caption),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(
                    17,
                    (i) => Icon(
                      Icons.circle,
                      size: 6,
                      color: i % 2 == 0 ? lilac : const Color(0xffffda99),
                      shadows: const [Shadow(color: lilac, blurRadius: 9)],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('Календарь входа', style: caption),
                Text(
                  now.month == 12
                      ? 'Мандаринабрь'
                      : [
                          'Январь',
                          'Февраль',
                          'Март',
                          'Апрель',
                          'Май',
                          'Июнь',
                          'Июль',
                          'Август',
                          'Сентябрь',
                          'Октябрь',
                          'Ноябрь',
                        ][now.month - 1],
                  style: heading.copyWith(fontSize: 22),
                ),
                Text('$month из $length'),
                const SizedBox(height: 10),
                LinearProgressIndicator(value: month / length, color: purple),
                const SizedBox(height: 12),
                SizedBox(
                  height: 70,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: length,
                    separatorBuilder: (_, i) => const SizedBox(width: 6),
                    itemBuilder: (_, i) => box(
                      SizedBox(
                        width: 38,
                        child: Column(
                          children: [
                            Text('${i + 1}', style: caption),
                            const SizedBox(height: 5),
                            if (i < month)
                              const Icon(Icons.check_circle, color: purple)
                            else
                              SvgPicture.asset('assets/coin.svg', height: 24),
                          ],
                        ),
                      ),
                      color: const Color(0xff24242d),
                      radius: 8,
                      pad: 7,
                    ),
                  ),
                ),
              ],
            ),
            pad: 16,
          ),
        ],
      ],
    );
  }
}
