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
  (Icons.sensors, 'Эфир'),
  (Icons.chat_bubble_outline, 'Чат'),
  (Icons.book_outlined, 'Боевой пропуск'),
  (Icons.event_available, 'Ежедневный вход'),
  (Icons.emoji_events_outlined, 'Достижения'),
  (Icons.trending_up, 'Уровни'),
  (Icons.style_outlined, 'Карточки'),
  (Icons.video_library_outlined, 'Моя коллекция'),
  (Icons.bolt, 'Битва'),
  (Icons.palette_outlined, 'Косметика'),
  (Icons.history, 'История'),
  (Icons.settings_outlined, 'Источники'),
];
void menu(
  BuildContext context,
  SharedPreferences prefs,
  ValueChanged<String> select,
) {
  final xp = prefs.getInt('xp') ?? 0;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xff161620),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => FractionallySizedBox(
      heightFactor: .85,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  box(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 25,
                            backgroundColor: Color(0xff8853c1),
                            child: Text(
                              'A',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                              ),
                            ),
                          ),
                          title: Text(
                            'AniLux',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('Локальный профиль', style: caption),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Уровень ${1 + xp ~/ 100}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text('${xp % 100} / 100 XP', style: caption),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: xp % 100 / 100,
                          color: lilac,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            balance(prefs.getInt('coins') ?? 0),
                            const Text(
                              '   Баланс AniMON',
                              style: TextStyle(color: muted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    color: const Color(0xff1e1e29),
                  ),
                  for (int i = 0; i < tiles.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          for (final t in tiles.skip(i).take(2)) ...[
                            if (t != tiles[i]) const SizedBox(width: 8),
                            Expanded(
                              child: box(
                                SizedBox(
                                  height: 38,
                                  child: Row(
                                    children: [
                                      Icon(
                                        t.$1,
                                        size: 20,
                                        color: Colors.white70,
                                      ),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Text(
                                          t.$2,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            height: 1.15,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                color: const Color(0xff22222d),
                                radius: 11,
                                pad: 9,
                                tap: () {
                                  Navigator.pop(ctx);
                                  select(t.$2);
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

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
        if (pass) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset('assets/season2-hero.webp'),
          ),
          const SizedBox(height: 16),
          box(Text('Сезон 2   ·   ${p.getInt("xp") ?? 0} XP', style: heading)),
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
