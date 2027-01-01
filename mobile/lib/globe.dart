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
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final off = MediaQuery.disableAnimationsOf(context);
    final group = sections.values.elementAt(index);
    return SafeArea(
      top: false,
      child: GestureDetector(
        onHorizontalDragEnd: (d) => setState(
          () => index =
              (index + ((d.primaryVelocity ?? 0) > 0 ? -1 : 1)) %
              sections.length,
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .79,
          ),
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xff344981), Color(0xff102544), Color(0xff09172c)],
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    TweenAnimationBuilder<double>(
                      duration: off
                          ? Duration.zero
                          : const Duration(milliseconds: 880),
                      tween: Tween(begin: off ? 1.0 : 0.0, end: 1.0),
                      builder: (_, v, _) => CustomPaint(
                        size: const Size(84, 74),
                        painter: FestivalHost(v),
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Зимний фестиваль',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const CloseButton(color: Colors.white),
                  ],
                ),
                Row(
                  children: [
                    for (int i = 0; i < sections.length; i++)
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => index = i),
                          child: Column(
                            children: [
                              Container(
                                width: 2,
                                height: 9,
                                color: Colors.white54,
                              ),
                              AnimatedContainer(
                                duration: off
                                    ? Duration.zero
                                    : const Duration(milliseconds: 230),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                height: 40,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: index == i
                                      ? const Color(0xffffca92)
                                      : const Color(0xff295281),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.white38),
                                  boxShadow: ifGlow(i),
                                ),
                                child: Center(
                                  child: FittedBox(
                                    child: Text(
                                      sections.keys.elementAt(i),
                                      style: TextStyle(
                                        color: index == i
                                            ? const Color(0xff372141)
                                            : Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                width: 3,
                                height: 7,
                                color: Colors.amberAccent,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => Navigator.pop(context, 'Вместе'),
                  icon: const Icon(Icons.groups, color: ice),
                  label: const Text(
                    'Смотреть вместе',
                    style: TextStyle(color: ice),
                  ),
                ),
                AnimatedSwitcher(
                  duration: off
                      ? Duration.zero
                      : const Duration(milliseconds: 240),
                  child: Wrap(
                    key: ValueKey(index),
                    alignment: WrapAlignment.center,
                    runSpacing: 10,
                    children: [
                      for (final e in group.entries)
                        SizedBox(
                          width: (MediaQuery.sizeOf(context).width - 26) / 3,
                          child: InkWell(
                            onTap: () => Navigator.pop(context, e.key),
                            child: Column(
                              children: [
                                DecoratedBox(
                                  decoration: const ShapeDecoration(
                                    shape: StarBorder.polygon(
                                      sides: 6,
                                      pointRounding: .18,
                                    ),
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(0xffccfaff),
                                        Color(0xff69b1ff),
                                        Color(0xffad9fff),
                                      ],
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(15),
                                    child: Icon(
                                      e.value,
                                      color: Color(0xff122a51),
                                    ),
                                  ),
                                ),
                                Text(
                                  e.key,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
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
    );
  }

  List<BoxShadow>? ifGlow(int i) => index == i
      ? const [BoxShadow(color: Color(0x66ffab63), blurRadius: 14)]
      : null;
}

class FestivalHost extends CustomPainter {
  final double phase;
  FestivalHost(this.phase);
  @override
  void paint(Canvas c, Size size) {
    void oval(double x, double y, double w, double h, int color) => c.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: w, height: h),
      Paint()..color = Color(color),
    );
    const hair = 0xff382957, skin = 0xffffe0cc, scarf = 0xffeb5278;
    oval(38, 39, 60, 61, hair);
    oval(38, 64, 41, 20, 0xff8de3ff);
    oval(38, 38, 48, 43, skin);
    oval(31, 20, 39, 16, hair);
    oval(52, 23, 19, 17, hair);
    for (final x in [28.0, 48.0]) {
      oval(x, 39, 7, 11, hair);
      oval(x - 1, 37, 3, 3, 0xffffffff);
      oval(x, 47, 9, 4, 0xffffa4ae);
    }
    c.drawArc(
      const Rect.fromLTWH(34, 43, 8, 7),
      0,
      pi,
      false,
      Paint()
        ..color = const Color(hair)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    oval(38, 12, 47, 14, 0xff85dffa);
    oval(44, 6, 12, 12, 0xffffffff);
    oval(20, 65, 13, 17, scarf);
    oval(38, 58, 48, 12, scarf);
    c.save();
    c.translate(62, 66);
    c.rotate(.44 + sin(phase * 4 * pi) * .38);
    oval(0, -11, 12, 26, 0xff8de3ff);
    oval(0, -25, 15, 19, scarf);
    oval(-7, -22, 8, 10, scarf);
    c.restore();
  }

  @override
  bool shouldRepaint(FestivalHost old) => phase != old.phase;
}
