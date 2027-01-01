import 'mascot.dart';
import 'dart:ui' show ImageFilter;
import 'dart:math';
import 'package:flutter/material.dart';
import 'design.dart';
import 'winter.dart';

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
          final h = w * .80;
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
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: WinterGlass(
                                  turn,
                                  frostMotion.value &&
                                      !MediaQuery.disableAnimationsOf(context),
                                ),
                              ),
                            ),
                          ),
                        ),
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
                          bottom: h * .065,
                          child: SizedBox(
                            width: w * .60,
                            height: h * .36,
                            child: FilledButton(
                              onPressed: () => Navigator.pop(context, 'Вместе'),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xff0d4682),
                                foregroundColor: Colors.white,
                                elevation: 4,
                                shadowColor: const Color(0xffa4e6ff),
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  4,
                                  10,
                                  9,
                                ),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Stack(
                                      alignment: Alignment.bottomCenter,
                                      children: [
                                        Container(
                                          width: 76,
                                          height: 12,
                                          decoration: const BoxDecoration(
                                            color: Color(0xffdef6ff),
                                            borderRadius: BorderRadius.all(
                                              Radius.elliptical(38, 6),
                                            ),
                                          ),
                                        ),
                                        const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            LuxPet(size: 47),
                                            LuxPet(size: 35, alternate: true),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const Text(
                                      'Смотреть вместе',
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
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
      top: h * (.11 + .44 * (1 - cos(a))),
      width: width,
      height: h * .26,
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
                    gradient: const RadialGradient(
                      center: Alignment(-.4, -.55),
                      colors: [
                        Color(0xe1f6ffff),
                        Color(0x8867b9ff),
                        Color(0x7b2461a0),
                      ],
                    ),
                    border: Border.all(color: Colors.white54),
                    boxShadow: const [
                      BoxShadow(color: Color(0x4054beff), blurRadius: 14),
                    ],
                  ),
                  child: Icon(entry.value, color: const Color(0xff072542)),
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

class WinterGlass extends CustomPainter {
  final Animation<double> turn;
  final bool snow;
  WinterGlass(this.turn, this.snow) : super(repaint: turn);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final cap = Path()
      ..moveTo(0, h * .72)
      ..cubicTo(w * .05, -h * .20, w * .94, -h * .20, w, h * .72)
      ..cubicTo(w * .83, h * .13, w * .72, h * .19, w * .57, h * .11)
      ..cubicTo(w * .39, h * .20, w * .25, h * .05, 0, h * .72)
      ..close();
    canvas.drawPath(
      cap,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xffcaebff), Color(0x208acfff)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawOval(
      Rect.fromLTWH(w * .22, h * .14, w * .44, h * .14),
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x7fffffff), Color(0x00ffffff)],
        ).createShader(Rect.fromLTWH(w * .22, h * .14, w * .44, h * .14)),
    );
    final bank = Path()
      ..moveTo(0, h * .87)
      ..quadraticBezierTo(w * .24, h * .69, w * .48, h * .90)
      ..quadraticBezierTo(w * .72, h * .75, w, h * .89)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bank,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xfff1fbff), Color(0xff8ac6f3)],
        ).createShader(Rect.fromLTWH(0, h * .74, w, h * .26)),
    );
    for (final (x, y, scale) in [
      (w * .16, h * .85, w * .09),
      (w * .25, h * .81, w * .065),
      (w * .80, h * .83, w * .11),
      (w * .88, h * .87, w * .07),
    ]) {
      for (int i = 0; i < 3; i++) {
        final top = y - scale * (1.24 - i * .24),
            width = scale * (.26 + i * .09);
        final tree = Path()
          ..moveTo(x, top)
          ..lineTo(x - width, top + scale * .61)
          ..lineTo(x + width, top + scale * .61)
          ..close();
        canvas.drawPath(
          tree,
          Paint()
            ..color = i == 0
                ? const Color(0xffe6f8ff)
                : const Color(0xff4c9fc7),
        );
      }
    }
    if (snow) {
      final paint = Paint()..color = const Color(0x99ffffff);
      for (int i = 0; i < 20; i++) {
        final dx = ((i * .3819 + turn.value * .075) % 1) * w;
        final dy = ((i * .618 + 1 - turn.value.abs() * .12) % 1) * h;
        canvas.drawCircle(Offset(dx, dy), 1 + i % 3 * .58, paint);
      }
    }
  }

  @override
  bool shouldRepaint(WinterGlass oldDelegate) =>
      oldDelegate.turn != turn || oldDelegate.snow != snow;
}
