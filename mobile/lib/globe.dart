import 'dart:ui' show ImageFilter;
import 'dart:math';
import 'package:flutter/material.dart';
import 'design.dart';
import 'winter.dart';

const sections = {
  'Личное': {
    'Настройки': Icons.tune,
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
            for (final item in group.value.entries)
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

class _Globe extends State<Globe> with SingleTickerProviderStateMixin {
  final items = sections.values.expand((group) => group.entries).toList();
  late final turn = AnimationController.unbounded(vsync: this);
  @override
  void dispose() {
    turn.dispose();
    super.dispose();
  }

  void settle(double speed) {
    final target = (turn.value - speed.clamp(-2600, 2600) / 650)
        .roundToDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      turn.value = target;
      return;
    }
    turn.animateTo(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final ink = light ? const Color(0xff123660) : Colors.white;
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (_, bounds) {
          final w = min(540.0, min(bounds.maxWidth, bounds.maxHeight * 1.32));
          final h = w * .69;
          return Center(
            heightFactor: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: Radius.elliptical(w / 2, h * .90),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: reducedEffects.value ? 0 : 7,
                  sigmaY: reducedEffects.value ? 0 : 7,
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (_) => turn.stop(),
                  onHorizontalDragUpdate: (d) =>
                      turn.value -= d.delta.dx / (w * .29),
                  onHorizontalDragEnd: (d) =>
                      settle(d.velocity.pixelsPerSecond.dx),
                  onHorizontalDragCancel: () => settle(0),
                  child: Container(
                    width: w,
                    height: h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.elliptical(w / 2, h * .90),
                      ),
                      border: Border.all(color: ice, width: 1.5),
                      gradient: RadialGradient(
                        center: const Alignment(0, .6),
                        radius: .85,
                        colors: light
                            ? const [
                                Colors.white,
                                Color(0xf5cdeeff),
                                Color(0xdd82cdfd),
                              ]
                            : const [
                                Color(0xfc071934),
                                Color(0xf11b4371),
                                Color(0xe555adf1),
                              ],
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            child: WinterSky(
                              const SizedBox.expand(),
                              snowOnly: true,
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: AnimatedBuilder(
                            animation: turn,
                            builder: (_, child) {
                              final center = turn.value.floor();
                              return Stack(
                                children: [
                                  for (int i = center - 2; i <= center + 2; i++)
                                    if ((i - turn.value).abs() < 1.43)
                                      arcLink(i, w, h, ink),
                                ],
                              );
                            },
                          ),
                        ),
                        Positioned(
                          bottom: h * .035,
                          child: FilledButton.icon(
                            onPressed: () => Navigator.pop(context, 'Профиль'),
                            icon: const Icon(Icons.person_rounded),
                            label: const Text('Профиль'),
                          ),
                        ),
                        for (final side in [-1, 1])
                          Positioned(
                            bottom: 0,
                            left: side < 0 ? 12 : null,
                            right: side > 0 ? 12 : null,
                            child: IconButton(
                              color: ink,
                              tooltip: side < 0
                                  ? 'Назад по дуге'
                                  : 'Дальше по дуге',
                              onPressed: () => settle(-650.0 * side),
                              icon: Icon(
                                side < 0
                                    ? Icons.chevron_left
                                    : Icons.chevron_right,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget arcLink(int i, double w, double h, Color ink) {
    final delta = i - turn.value;
    final a = delta * .89;
    final entry = items[i % items.length];
    final width = w * .27;
    return Positioned(
      key: ValueKey(i),
      left: w * .5 + sin(a) * w * .37 - width / 2,
      top: h * (.08 + .63 * (1 - cos(a))),
      width: width,
      height: h * .40,
      child: Opacity(
        opacity: ((1.43 - delta.abs()) / .43).clamp(0, 1),
        child: InkWell(
          onTap: () => Navigator.pop(context, entry.key),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white24,
                    border: Border.all(color: Colors.white54),
                    boxShadow: const [
                      BoxShadow(color: Color(0x4054beff), blurRadius: 14),
                    ],
                  ),
                  child: Icon(entry.value, color: ink),
                ),
                const SizedBox(height: 5),
                Text(
                  entry.key.replaceFirst(' ', '\n'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: ink,
                    height: 1.12,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
