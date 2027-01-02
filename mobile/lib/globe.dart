import 'mascot.dart';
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

class Globe extends StatelessWidget {
  const Globe({super.key});
  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: .9,
    maxChildSize: .96,
    minChildSize: .3,
    builder: (context, controller) => Stack(
      children: [
        Positioned.fill(
          top: 34,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(30),
              ),
              border: Border.all(color: const Color(0x9988dfff)),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xf334668e),
                  Color(0xf5112949),
                  Color(0xf707122b),
                ],
                stops: [0, .32, 1],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 22),
              child: ListView(
                controller: controller,
                padding: EdgeInsets.fromLTRB(
                  14,
                  8,
                  14,
                  MediaQuery.paddingOf(context).bottom + 18,
                ),
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xff2459ce),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () => Navigator.pop(context, 'Вместе'),
                    icon: const Icon(Icons.groups_rounded),
                    label: const Text('Смотреть вместе'),
                  ),
                  for (final group in sections.entries) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 18, bottom: 10),
                      child: Text(
                        group.key,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 19,
                        ),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (context, bounds) {
                        final cols =
                            (bounds.maxWidth /
                                    MediaQuery.textScalerOf(context).scale(96))
                                .floor()
                                .clamp(1, 5);
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final e in group.value.entries)
                              if (e.key != 'Вместе')
                                SizedBox(
                                  width:
                                      (bounds.maxWidth - 8 * (cols - 1)) / cols,
                                  child: Material(
                                    color: const Color(0x92264770),
                                    borderRadius: BorderRadius.circular(17),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(17),
                                      onTap: () =>
                                          Navigator.pop(context, e.key),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                          horizontal: 3,
                                        ),
                                        child: Column(
                                          children: [
                                            Icon(
                                              e.value,
                                              color: const Color(0xff9ae4ff),
                                              size: 26,
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              e.key,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const Positioned(
          top: 32,
          left: 20,
          right: 20,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Color(0xffc4efff),
                    Colors.white,
                    Color(0xffc4efff),
                    Colors.transparent,
                  ],
                ),
              ),
              child: SizedBox(height: 4),
            ),
          ),
        ),
        const Align(
          alignment: Alignment.topCenter,
          child: IgnorePointer(
            child: TickerMode(enabled: false, child: LuxPet(size: 54)),
          ),
        ),
      ],
    ),
  );
}
