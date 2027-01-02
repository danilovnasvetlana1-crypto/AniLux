import 'member.dart';
import 'library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'design.dart';

String today() => DateTime.now().toIso8601String().split('T').first;
Future<void> creditVisit(SharedPreferences p, String date) async {
  final days = p.getStringList('visits') ?? [];
  if (days.contains(date)) return;
  await p.setStringList('visits', [...days, date]);
  await p.setInt('coins', (p.getInt('coins') ?? 0) + 10);
}

bool completeQuest(SharedPreferences p, String key, String date) {
  if (p.getString(key) == date) return false;
  p.setString(key, date);
  p.setInt('xp', (p.getInt('xp') ?? 0) + 10);
  return true;
}

const passGoals = [10, 30, 60, 100, 150, 200, 300, 500, 1000];
bool claimPass(SharedPreferences p, int n) {
  if (!passGoals.contains(n) ||
      (p.getInt('xp') ?? 0) < n ||
      p.containsKey('reward$n'))
    return false;
  p.setBool('reward$n', true);
  p.setInt('coins', (p.getInt('coins') ?? 0) + 20);
  return true;
}

Set<int> calendarDays(Iterable<String> dates, DateTime now) => {
  for (final date in dates)
    if (DateTime.tryParse(date) case final d?
        when d.year == now.year && d.month == now.month)
      d.day,
};

List<(String, int, int, String)> deviceGoals(SharedPreferences p, Library lib) {
  final visits = p.getStringList('visits')?.toSet().length ?? 0;
  final history = lib.rows('history');
  final genres = history
      .expand((item) => (item['genres'] as List?) ?? [])
      .whereType<String>()
      .where((g) => g.trim().isNotEmpty)
      .toSet();
  return [
    ('Первый просмотр', history.length, 1, 'аниме'),
    ('Моя подборка', lib.rows('saved').length, 3, 'в списке'),
    ('Три жанра', genres.length, 3, 'жанра'),
    ('В самое сердце', lib.rows('favorites').length, 1, 'в избранном'),
    ('Путешественник', history.length, 10, 'аниме'),
    ('Семь встреч', visits, 7, 'дн.'),
    ('Месяц с AniLux', visits, 30, 'дн.'),
    for (final n in [30, 100, 300, 1000])
      ('Квесты · $n XP', p.getInt('xp') ?? 0, n, 'XP'),
  ];
}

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
  final VoidCallback? onAwards;
  final ValueChanged<String>? onTask;
  const Quests(this.prefs, this.pass, {super.key, this.onAwards, this.onTask});
  @override
  State<Quests> createState() => _Quests();
}

class _Quests extends State<Quests> {
  late bool pass = widget.pass;
  final calendar = ScrollController(
    initialScrollOffset: ((DateTime.now().day - 3).clamp(0, 28) * 58)
        .toDouble(),
  );
  @override
  void dispose() {
    calendar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.prefs;
    final lib = libraryFor(p, member.value['id']);
    final goals = deviceGoals(p, lib);
    final available = passGoals
        .where((n) => (p.getInt('xp') ?? 0) >= n && !p.containsKey('reward$n'))
        .length;
    final now = DateTime.now();
    final days = calendarDays(p.getStringList('visits') ?? [], now);
    final completed = [
      'search',
      'list',
      'play',
    ].where((k) => p.getString(k) == today()).length;
    final month = days.length;
    final length = DateTime(now.year, now.month + 1, 0).day;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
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
          Text(
            'Задания обновляются в полночь',
            style: secondaryLabel,
            textAlign: TextAlign.center,
          ),
        if (!pass && days.contains(now.day))
          ListTile(
            leading: const Icon(Icons.redeem_rounded),
            title: const Text('Награда дня получена'),
            subtitle: const Text('+10 AniMON за вход'),
            trailing: const Icon(Icons.check_circle_outline),
          ),
        const SizedBox(height: 18),
        if (!pass)
          box(
            Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.emoji_events_rounded,
                    color: Colors.amber,
                  ),
                  title: const Text('Личные открытия', style: heading),
                  subtitle: Text(
                    'Открыто ${goals.where((g) => g.$2 >= g.$3).length} из ${goals.length}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onAwards,
                ),
                for (final goal in goals.take(3))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      goal.$2 >= goal.$3
                          ? Icons.verified
                          : Icons.circle_outlined,
                    ),
                    title: Text(goal.$1),
                    trailing: Text('${goal.$2.clamp(0, goal.$3)} / ${goal.$3}'),
                  ),
              ],
            ),
          ),
        if (available > 0)
          TextButton.icon(
            onPressed: () => setState(() {
              if (pass) {
                for (final n in passGoals) {
                  claimPass(p, n);
                }
              } else {
                pass = true;
              }
            }),
            icon: const Icon(Icons.redeem),
            label: Text(
              pass
                  ? 'Забрать все · +${available * 20} AniMON'
                  : 'Награды пропуска · $available',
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
          for (final n in passGoals)
            ListTile(
              title: Text('$n XP · +20 AniMON'),
              trailing: FilledButton(
                onPressed:
                    (p.getInt('xp') ?? 0) < n || p.containsKey('reward$n')
                    ? null
                    : () {
                        setState(() {
                          claimPass(p, n);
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
                        style: secondaryLabel.copyWith(
                          color: lilac,
                          letterSpacing: 2,
                        ),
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
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      p.getString(t.$1) == today()
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                    ),
                    title: Text(t.$2),
                    subtitle: Text(
                      p.getString(t.$1) == today()
                          ? '+10 XP получено'
                          : '+10 XP',
                    ),
                    trailing: p.getString(t.$1) == today()
                        ? null
                        : const Icon(Icons.chevron_right),
                    onTap: p.getString(t.$1) == today()
                        ? null
                        : () => widget.onTask?.call(t.$1),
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
                Text('Календарь входа', style: secondaryLabel),
                Text(
                  now.month == 12
                      ? 'Декабрь'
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
                  height: 74,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    controller: calendar,
                    itemCount: length,
                    separatorBuilder: (_, i) => const SizedBox(width: 6),
                    itemBuilder: (_, i) => box(
                      SizedBox(
                        width: 38,
                        child: Column(
                          children: [
                            Text('${i + 1}', style: secondaryLabel),
                            const SizedBox(height: 5),
                            if (days.contains(i + 1))
                              const Icon(Icons.check_circle)
                            else
                              SvgPicture.asset('assets/coin.svg', height: 24),
                          ],
                        ),
                      ),
                      color: days.contains(i + 1)
                          ? purple.withValues(alpha: .18)
                          : panel,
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
