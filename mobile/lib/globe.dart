import 'mascot.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'design.dart';

const sections = {
  'Личное': {
    'Настройки': Icons.tune,
    'Профиль': Icons.person_outline,
    'Интересы': Icons.favorite_outline,
    'Уведомления': Icons.notifications_none,
    'Квесты': Icons.emoji_events_outlined,
    'Обои': Icons.wallpaper,
    'Аккаунт': Icons.manage_accounts_outlined,
  },
  'Сообщество': {
    'Вместе': Icons.groups_outlined,
    'Кланы': Icons.shield_outlined,
    'Зрители': Icons.people_outline,
    'Чат': Icons.chat_bubble_outline,
    'Друзья': Icons.person_add_alt,
    'Лента': Icons.forum_outlined,
  },
  'Прогресс': {
    'Боевой пропуск': Icons.book_outlined,
    'Ежедневный вход': Icons.event_available,
    'Достижения': Icons.emoji_events_outlined,
    'Уровни': Icons.trending_up,
    'Битва': Icons.bolt,
  },
  'Библиотека': {
    'Моя коллекция': Icons.video_library_outlined,
    'Косметика': Icons.palette_outlined,
    'История': Icons.history,
    'Избранное': Icons.favorite_border,
    'Список': Icons.bookmark_border,
  },
};
final globeEnabled = ValueNotifier(true);

class MenuList extends StatelessWidget {
  const MenuList({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Меню')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, 'Профиль'),
            icon: const Icon(Icons.person),
            label: const Text('Профиль'),
          ),
          for (final group in sections.entries) ...[
            const SizedBox(height: 18),
            SparkTitle(group.key),
            for (final item in group.value.entries.where(
              (item) => item.key != 'Профиль',
            ))
              ListTile(
                leading: Icon(item.value),
                title: Text(item.key),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(context, item.key),
              ),
          ],
        ],
      ),
    ),
  );
}

class Globe extends StatefulWidget {
  const Globe({super.key});
  @override
  State<Globe> createState() => _Globe();
}

class _Globe extends State<Globe> {
  int index = 0, position = 0;
  List<MapEntry<String, IconData>> get items {
    final group = sections.values.elementAt(index);
    return index == 0
        ? [MapEntry('Список', Icons.bookmark_outline), ...group.entries]
        : group.entries.toList();
  }

  void move(int delta) =>
      setState(() => position = (position + delta) % items.length);
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) {
        final size = bounds.biggest;
        final d = min(
          460.0,
          min(size.width - 12, max(208.0, size.height - 56)),
        );
        final duration = MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 350);
        final links = items;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 50,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (int i = 0; i < sections.length; i++)
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text(sections.keys.elementAt(i)),
                          selected: i == index,
                          onSelected: (_) => setState(() {
                            index = i;
                            position = 0;
                          }),
                        ),
                    ],
                  ),
                ),
                GestureDetector(
                  onHorizontalDragEnd: (v) =>
                      move((v.primaryVelocity ?? 0) < 0 ? 1 : -1),
                  child: Container(
                    width: d,
                    height: d,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: ice, width: 1.4),
                      gradient: const RadialGradient(
                        center: Alignment(0, -.25),
                        radius: .65,
                        colors: [
                          Color(0xee245182),
                          Color(0xf2071834),
                          Color(0xdd429ad2),
                        ],
                      ),
                      boxShadow: const [
                        BoxShadow(color: Color(0x554dbaff), blurRadius: 22),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          top: d * .44,
                          child: LuxPet(size: d * .23),
                        ),
                        Positioned.fill(
                          child: AnimatedSwitcher(
                            duration: duration,
                            child: Stack(
                              key: ValueKey((index, position)),
                              fit: StackFit.expand,
                              children: [
                                for (int i = 0; i < 3; i++)
                                  Positioned(
                                    left: d * (.055 + .295 * i),
                                    top: d * (i == 1 ? .045 : .26),
                                    width: d * .295,
                                    child: link(
                                      links[(i + position) % links.length],
                                      d,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: d * .19,
                          child: SizedBox(
                            width: d * .85,
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: 'Назад',
                                  onPressed: () => move(-1),
                                  icon: const Icon(
                                    Icons.chevron_left,
                                    color: ice,
                                  ),
                                ),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () =>
                                        Navigator.pop(context, 'Вместе'),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                    ),
                                    child: const FittedBox(
                                      child: Text(
                                        'Смотреть вместе',
                                        maxLines: 1,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Далее',
                                  onPressed: () => move(1),
                                  icon: const Icon(
                                    Icons.chevron_right,
                                    color: ice,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: d * .07,
                          child: Row(
                            children: [
                              for (int i = 0; i < links.length; i++)
                                Container(
                                  margin: const EdgeInsets.all(3),
                                  width: i == position ? 14 : 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: i == position ? ice : Colors.white38,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget link(MapEntry<String, IconData> entry, double d) => InkWell(
    onTap: () => Navigator.pop(context, entry.key),
    child: Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              Icons.ac_unit,
              size: d * .245,
              color: ice,
              shadows: const [Shadow(color: Colors.blue, blurRadius: 12)],
            ),
            CircleAvatar(
              radius: d * .065,
              backgroundColor: const Color(0xff153964),
              child: Icon(entry.value, color: Colors.white, size: d * .085),
            ),
          ],
        ),
        FittedBox(
          child: Text(
            entry.key,
            maxLines: 1,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontSize: 15,
            ),
          ),
        ),
      ],
    ),
  );
}
