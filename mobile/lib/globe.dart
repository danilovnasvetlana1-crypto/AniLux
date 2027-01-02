import 'dart:async';
import 'winter.dart';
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

class _Globe extends State<Globe> with TickerProviderStateMixin {
  int index = 0;
  final offset = ValueNotifier(0.0);
  late final wheel = AnimationController.unbounded(vsync: this);
  late final snow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 22),
  );
  Timer? idle;
  bool motion = false;
  int fingers = 0;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    motion = TickerMode.of(context) && !MediaQuery.disableAnimationsOf(context);
    if (motion) {
      if (!snow.isAnimating) snow.repeat();
    } else {
      snow.stop();
      wheel.stop();
    }
    schedule();
  }

  void schedule() {
    idle?.cancel();
    if (motion && fingers == 0)
      idle = Timer(
        const Duration(seconds: 5),
        () => move(wheel.value.round() + 1, auto: true),
      );
  }

  void move(int target, {bool auto = false}) {
    if (!motion) {
      wheel.value = target.toDouble();
      return;
    }
    wheel
        .animateTo(
          target.toDouble(),
          duration: Duration(milliseconds: auto ? 2300 : 230),
          curve: Curves.easeInOut,
        )
        .then((_) {
          if (mounted) schedule();
        });
  }

  void release(PointerEvent event) {
    if (--fingers == 0) {
      schedule();
      if (wheel.value != wheel.value.roundToDouble()) move(wheel.value.round());
    }
  }

  @override
  void dispose() {
    idle?.cancel();
    wheel.dispose();
    snow.dispose();
    offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final w = bounds.maxWidth;
        final h = min(w * .69, max(200.0, bounds.maxHeight - 48));
        final links = [
          if (index == 0) const MapEntry('Список', Icons.bookmark_outline),
          ...sections.values.elementAt(index).entries,
        ];
        final radius = BorderRadius.vertical(top: Radius.elliptical(w / 2, h));
        return Listener(
          onPointerDown: (_) {
            fingers++;
            idle?.cancel();
            wheel.stop();
          },
          onPointerUp: release,
          onPointerCancel: release,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (int i = 0; i < sections.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            showCheckmark: false,
                            label: Text(sections.keys.elementAt(i)),
                            selected: i == index,
                            onSelected: (_) {
                              wheel.value = 0;
                              setState(() => index = i);
                              schedule();
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (e) =>
                      wheel.value -= e.primaryDelta! / (w * .29),
                  child: Container(
                    width: w,
                    height: h,
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xff82faff),
                          Color(0xffa5cbff),
                          Color(0xffaca6ff),
                          Color(0xff79efef),
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.all(1.5),
                    child: ClipRRect(
                      borderRadius: radius,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment.bottomCenter,
                            radius: 1,
                            colors: [
                              Color(0xff091939),
                              Color(0xff163d70),
                              Color(0xff488fc5),
                            ],
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: IgnorePointer(
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: SkyPainter(snow, offset),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: h * .39,
                              child: RepaintBoundary(
                                child: LuxPet(size: h * .29),
                              ),
                            ),
                            Positioned.fill(
                              child: AnimatedBuilder(
                                animation: wheel,
                                builder: (_, child) {
                                  final start = wheel.value.floor();
                                  return Stack(
                                    children: [
                                      for (
                                        int i = start - 1;
                                        i <= start + 2;
                                        i++
                                      )
                                        if ((i - wheel.value).abs() < 1.5)
                                          orbit(
                                            i - wheel.value,
                                            links[(i + 1) % links.length],
                                            w,
                                            h,
                                          ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              bottom: 3,
                              width: w * .85,
                              child: Row(
                                children: [
                                  IconButton(
                                    tooltip: 'Назад',
                                    onPressed: () =>
                                        move(wheel.value.round() - 1),
                                    icon: const Icon(
                                      Icons.chevron_left,
                                      color: ice,
                                    ),
                                  ),
                                  Expanded(
                                    child: link(
                                      const MapEntry(
                                        'Вместе',
                                        Icons.groups_outlined,
                                      ),
                                      h * .76,
                                      label: 'Смотреть вместе',
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Далее',
                                    onPressed: () =>
                                        move(wheel.value.round() + 1),
                                    icon: const Icon(
                                      Icons.chevron_right,
                                      color: ice,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  Widget orbit(
    double phase,
    MapEntry<String, IconData> entry,
    double w,
    double h,
  ) {
    final a = phase * pi / 2;
    final scale = min(1.0, (1.5 - phase.abs()) * 3);
    return Positioned(
      key: ValueKey(entry.key),
      left: w * (.35 + .29 * sin(a)) - 1.5,
      top: h * (.36 - .30 * cos(a)),
      width: w * .30,
      child: Transform.scale(
        scale: scale,
        child: RepaintBoundary(child: link(entry, h)),
      ),
    );
  }

  Widget link(MapEntry<String, IconData> entry, double d, {String? label}) =>
      InkWell(
        onTap: () => Navigator.pop(context, entry.key),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.ac_unit,
                  size: d * .235,
                  color: ice,
                  shadows: const [Shadow(color: Colors.blue, blurRadius: 12)],
                ),
                CircleAvatar(
                  radius: d * .058,
                  backgroundColor: const Color(0xff153964),
                  child: Icon(entry.value, color: Colors.white, size: d * .085),
                ),
              ],
            ),
            FittedBox(
              child: Text(
                label ?? entry.key,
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
