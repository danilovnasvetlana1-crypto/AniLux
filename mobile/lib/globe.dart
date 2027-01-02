import 'mascot.dart';
import 'package:flutter/material.dart';
import 'design.dart' show PosterPress, luxWordmark;
import 'ice_ui.dart';
import 'member.dart';
import 'winter.dart';

final globeEnabled = ValueNotifier(true);
const _quick = {
  'Чат': Icons.chat_bubble_outline_rounded,
  'Друзья': Icons.people_outline_rounded,
  'Вместе': Icons.groups_outlined,
  'Зрители': Icons.visibility_outlined,
};
const _groups = [
  (
    'Смотреть',
    'Каталог и выбор наугад',
    Icons.play_circle_outline,
    {'Каталог': Icons.explore_outlined, 'Случайное': Icons.shuffle},
  ),
  (
    'Моё',
    'Профиль, списки и оформление',
    Icons.bookmarks_outlined,
    {
      'Профиль': Icons.person_outline,
      'Список': Icons.bookmark_outline,
      'История': Icons.history,
      'Избранное': Icons.favorite_outline,
      'Моя коллекция': Icons.video_library_outlined,
      'Интересы': Icons.interests_outlined,
      'Обои': Icons.wallpaper,
      'Косметика': Icons.palette_outlined,
    },
  ),
  (
    'Награды',
    'Квесты, уровни и достижения',
    Icons.emoji_events_outlined,
    {
      'Квесты': Icons.flag_outlined,
      'Боевой пропуск': Icons.book_outlined,
      'Достижения': Icons.emoji_events_outlined,
      'Уровни': Icons.trending_up,
      'Битва': Icons.bolt_outlined,
    },
  ),
  (
    'Сообщество',
    'Кланы и лента',
    Icons.forum_outlined,
    {
      'Кланы': Icons.shield_outlined,
      'Лента': Icons.dynamic_feed_outlined,
      ..._quick,
    },
  ),
];
const _library = {
  'Друзья': Icons.people_outline_rounded,
  'Список': Icons.bookmark_outline,
  'История': Icons.history,
  'Избранное': Icons.favorite_outline,
};
const _gap = SizedBox(height: 12);
const _title = TextStyle(fontWeight: FontWeight.w700, fontSize: 18);
bool _day(BuildContext c) => Theme.of(c).brightness == Brightness.light;
Color _ice(BuildContext c) =>
    _day(c) ? const Color(0xff09639d) : const Color(0xff9deaff);
void _open(BuildContext c, String name) => Navigator.pop(c, name);
Widget _card(
  BuildContext c,
  Widget child, {
  double inset = 14,
  bool reward = false,
}) => Container(
  padding: EdgeInsets.all(inset),
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(24),
    border: Border.all(
      color: _day(c) ? const Color(0x66518fca) : const Color(0x609deaff),
    ),
    boxShadow: _day(c)
        ? const [
            BoxShadow(
              color: Color(0x14518fca),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ]
        : null,
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: reward
          ? (_day(c)
                ? const [
                    Color(0xffc4f6ff),
                    Color(0xfff4faff),
                    Color(0xffe1dfff),
                  ]
                : const [
                    Color(0xff176578),
                    Color(0xff193969),
                    Color(0xff493e81),
                  ])
          : _day(c)
          ? const [Colors.white, Color(0xffdcefff)]
          : const [Color(0xee214873), Color(0xee102340)],
    ),
  ),
  child: reward ? CustomPaint(painter: _Forest(_day(c)), child: child) : child,
);
Widget _icon(BuildContext c, IconData icon) {
  final tint = switch (icon) {
    Icons.flag_outlined ||
    Icons.favorite_outline ||
    Icons.visibility_outlined ||
    Icons.forum_outlined =>
      _day(c) ? const Color(0xff973965) : const Color(0xffffb5dc),
    Icons.tune_rounded ||
    Icons.groups_outlined ||
    Icons.history ||
    Icons.bookmarks_outlined =>
      _day(c) ? const Color(0xff6044ae) : const Color(0xffc8bbff),
    Icons.people_outline_rounded || Icons.play_circle_outline =>
      _day(c) ? const Color(0xff006659) : const Color(0xff82f0da),
    Icons.emoji_events_outlined || Icons.notifications_none =>
      _day(c) ? const Color(0xff864706) : const Color(0xffffd589),
    _ => _ice(c),
  };
  return Container(
    width: 46,
    height: 46,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: tint.withValues(alpha: .48)),
      gradient: RadialGradient(
        center: const Alignment(-.4, -.6),
        radius: 1.3,
        colors: [tint.withValues(alpha: .24), const Color(0x185098ff)],
      ),
    ),
    child: Icon(icon, color: tint),
  );
}

Widget _row(BuildContext c, String label, IconData icon, {String? target}) =>
    IcePress(
      Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 3,
          ),
          leading: Icon(icon, color: _ice(c)),
          title: Text(label),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _open(c, target ?? label),
        ),
      ),
    );
Widget _rounds(BuildContext c, Map<String, IconData> links) => LayoutBuilder(
  builder: (c, b) {
    final columns = (b.maxWidth / MediaQuery.textScalerOf(c).scale(72))
        .floor()
        .clamp(1, links.length);
    final n = columns == 3 && links.length == 4 ? 2 : columns;
    return Wrap(
      alignment: WrapAlignment.spaceEvenly,
      runSpacing: 12,
      children: [
        for (final e in links.entries)
          SizedBox(
            width: b.maxWidth / n,
            child: PosterPress(
              InkWell(
                borderRadius: BorderRadius.circular(20),
                splashColor: const Color(0x4465ccff),
                onTap: () => _open(c, e.key),
                child: Column(
                  children: [
                    _icon(c, e.value),
                    const SizedBox(height: 6),
                    Text(
                      e.key,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  },
);
Widget _avatar(BuildContext c, Member m, double size) => PosterPress(
  InkWell(
    customBorder: const CircleBorder(),
    onTap: () => _open(c, m['nick'] == null ? 'Аккаунт' : 'Профиль'),
    child: Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xff153457),
        border: Border.all(color: const Color(0xffb9f3ff), width: 2),
        boxShadow: const [BoxShadow(color: Color(0x6665ccff), blurRadius: 10)],
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xff66adff)),
        ),
        child: IconTheme(
          data: const IconThemeData(color: Colors.white),
          child: m['avatar'] == null
              ? TickerMode(enabled: false, child: LuxPet(size: size))
              : face(m['avatar'], size),
        ),
      ),
    ),
  ),
);
bool _known(Member m) => m['seconds'] is int && m['days'] is int;
Widget _name(BuildContext c, Member m, {bool profile = false, int? coins}) {
  final handle =
      m['handle'] ?? (m['place'] == null ? null : 'lux_${m["place"]}');
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(m['nick'] ?? 'Гость', style: _title),
      if (!_known(m) && coins != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text.rich(
            TextSpan(
              children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(Icons.toll_rounded, size: 16, color: _ice(c)),
                ),
                TextSpan(text: ' Баланс · $coins'),
              ],
            ),
            style: TextStyle(
              color: _ice(c),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      if (handle != null) Text('@$handle', style: TextStyle(color: _ice(c))),
      if (profile && _known(m) && badge(m) != 'Без титула')
        Text(
          badge(m),
          style: TextStyle(color: _ice(c), fontWeight: FontWeight.bold),
        ),
    ],
  );
}

Widget _progress(BuildContext c, Member m, {int? coins, bool profile = false}) {
  final known = _known(m);
  final xp = known ? points(m) : null;
  if (!known && coins == null) return const SizedBox.shrink();
  return _card(
    c,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (profile && known && coins != null)
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              label: 'Баланс',
              child: Text.rich(
                TextSpan(
                  children: [
                    WidgetSpan(
                      child: Icon(Icons.toll_rounded, size: 18, color: _ice(c)),
                    ),
                    TextSpan(text: ' $coins'),
                  ],
                ),
              ),
            ),
          ),
        if (profile && known)
          LayoutBuilder(
            builder: (c, b) => Wrap(
              alignment: WrapAlignment.center,
              runSpacing: 10,
              children: [
                for (final e in [
                  ('Уровень', '${1 + xp! ~/ 100}'),
                  (
                    'Просмотр',
                    '${m["seconds"] ~/ 3600} ч ${m["seconds"] ~/ 60 % 60} м',
                  ),
                  ('Дней входа', '${m["days"]}'),
                ])
                  SizedBox(
                    width:
                        b.maxWidth /
                        (b.maxWidth >= MediaQuery.textScalerOf(c).scale(228)
                            ? 3
                            : 1),
                    child: Column(
                      children: [
                        Text(
                          e.$2,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          e.$1,
                          style: const TextStyle(fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          )
        else
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 6,
            children: [
              if (xp != null) Text('Уровень ${1 + xp ~/ 100}', style: _title),
              if (coins != null)
                Semantics(
                  label: 'Баланс',
                  child: Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          child: Icon(
                            Icons.toll_rounded,
                            size: 19,
                            color: _ice(c),
                          ),
                        ),
                        TextSpan(text: ' $coins'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        if (!profile && known && badge(m) != 'Без титула') Text(badge(m)),
        if (xp != null) ...[
          _gap,
          ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: ColoredBox(
              color: const Color(0x402e79bf),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: xp % 100 / 100,
                  child: Container(
                    height: 8,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xff315bff),
                          Color(0xff49caff),
                          Color(0xffe1fbff),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text('${xp % 100} / 100 XP', style: TextStyle(color: _ice(c))),
        ],
      ],
    ),
  );
}

class MenuList extends StatelessWidget {
  final int? coins;
  final List<String>? pins;
  final ValueChanged<List<String>>? onSave;
  const MenuList({super.key, this.coins, this.pins, this.onSave});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Globe(full: true, coins: coins, pins: pins, onSave: onSave),
    ),
  );
}

class Globe extends StatelessWidget {
  final int? coins;
  final bool full;
  final List<String>? pins;
  final ValueChanged<List<String>>? onSave;
  const Globe({
    super.key,
    this.coins,
    this.full = false,
    this.pins,
    this.onSave,
  });
  @override
  Widget build(BuildContext context) {
    Widget surface(ScrollController? controller) => Material(
      color: _day(context) ? const Color(0xffedf7ff) : const Color(0xff091831),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(full ? 0 : 32),
        ),
        side: const BorderSide(color: Color(0x6665ccff)),
      ),
      clipBehavior: Clip.antiAlias,
      child: WinterSky(
        ValueListenableBuilder(
          valueListenable: member,
          builder: (c, m, _) => ListView(
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              20 + MediaQuery.paddingOf(c).bottom,
            ),
            children: [
              if (!full)
                Center(
                  child: Container(
                    height: 4,
                    width: 46,
                    decoration: BoxDecoration(
                      color: _ice(c),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              _gap,
              CustomPaint(
                painter: const _Lights(),
                child: Row(
                  children: [
                    _avatar(c, m, 44),
                    const SizedBox(width: 10),
                    Expanded(
                      child: m['nick'] == null
                          ? InkWell(
                              onTap: () => _open(c, 'Аккаунт'),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _name(c, m, coins: coins),
                                  Text(
                                    'Войти',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _ice(c),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : _name(c, m, coins: coins),
                    ),
                    IconButton(
                      tooltip: 'Уведомления',
                      onPressed: () => _open(c, 'Уведомления'),
                      icon: const Icon(Icons.notifications_none_rounded),
                    ),
                    const CloseButton(),
                  ],
                ),
              ),
              _gap,
              if (_known(m)) ...[_progress(c, m, coins: coins), _gap],
              _Shortcuts(pins, onSave),
              _gap,
              _reward(c),
              _gap,
              for (final g in _groups) ...[
                _card(
                  c,
                  Theme(
                    data: Theme.of(
                      c,
                    ).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      key: PageStorageKey(g.$1),
                      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                      leading: _icon(c, g.$3),
                      title: Text(
                        g.$1,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        g.$2,
                        style: TextStyle(fontSize: 13, color: _ice(c)),
                      ),
                      children: [
                        for (final e in g.$4.entries)
                          ListTile(
                            leading: Icon(e.value, color: _ice(c)),
                            title: Text(e.key),
                            onTap: () => _open(c, e.key),
                          ),
                      ],
                    ),
                  ),
                  inset: 0,
                ),
                _gap,
              ],
              _row(c, 'Топ зрителей', Icons.leaderboard_outlined),
              _gap,
              _row(c, 'Аккаунт', Icons.manage_accounts_outlined),
              _gap,
              _row(c, 'Настройки', Icons.tune_rounded),
              _gap,
              _signature(c),
            ],
          ),
        ),
        snowOnly: true,
      ),
    );
    if (full) return surface(null);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .92,
      maxChildSize: .98,
      minChildSize: .35,
      builder: (c, controller) => TweenAnimationBuilder<double>(
        duration: MediaQuery.disableAnimationsOf(c)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        tween: Tween(begin: 0, end: 1),
        child: surface(controller),
        builder: (_, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - Curves.easeOutBack.transform(t))),
            child: child,
          ),
        ),
      ),
    );
  }
}

Widget _reward(BuildContext c) => PosterPress(
  InkWell(
    onTap: () => _open(c, 'Ежедневный вход'),
    child: _card(
      c,
      Row(
        children: [
          const CustomPaint(size: Size(64, 50), painter: _Chest()),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Награда дня', style: _title),
                Text(
                  'Ежедневный вход',
                  style: TextStyle(color: _ice(c), fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: _ice(c)),
        ],
      ),
      reward: true,
    ),
  ),
);
Widget _line(
  BuildContext c,
  String text,
  String hint,
  IconData icon, {
  String? action,
}) => ListTile(
  dense: true,
  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
  leading: _icon(c, icon),
  title: Text(
    text,
    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
  ),
  subtitle: Text(hint, style: TextStyle(color: _ice(c), fontSize: 12)),
  trailing: const Icon(Icons.chevron_right_rounded),
  onTap: () => _open(c, action ?? text),
);

class IceProfile extends StatefulWidget {
  final int saved, history;
  final int? coins;
  const IceProfile(this.saved, this.history, {super.key, this.coins});
  @override
  State<IceProfile> createState() => _IceProfile();
}

class _IceProfile extends State<IceProfile> {
  final distance = ValueNotifier(0.0);
  @override
  void dispose() {
    distance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (c, b) => GestureDetector(
      onHorizontalDragUpdate: (d) =>
          distance.value = (distance.value + d.delta.dx).clamp(0.0, b.maxWidth),
      onHorizontalDragCancel: () => distance.value = 0,
      onHorizontalDragEnd: (d) {
        if (distance.value > b.maxWidth * .23 ||
            d.velocity.pixelsPerSecond.dx > 400) {
          Navigator.pop(c);
        } else {
          distance.value = 0;
        }
      },
      child: ValueListenableBuilder(
        valueListenable: distance,
        builder: (_, x, child) =>
            Transform.translate(offset: Offset(x, 0), child: child),
        child: RepaintBoundary(
          child: Material(
            color: _day(c) ? const Color(0xffedf7ff) : const Color(0xff091831),
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(26),
            ),
            clipBehavior: Clip.antiAlias,
            child: WinterSky(
              SafeArea(
                left: false,
                child: ValueListenableBuilder(
                  valueListenable: member,
                  builder: (c, m, _) => ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(painter: const _Peaks()),
                          ),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  stops: const [0, .30, .56, 1],
                                  colors: [
                                    Colors.transparent,
                                    Colors.transparent,
                                    (_day(c)
                                            ? const Color(0xffedf7ff)
                                            : const Color(0xff091831))
                                        .withAlpha(248),
                                    _day(c)
                                        ? const Color(0xffedf7ff)
                                        : const Color(0xff091831),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      tooltip: 'Уведомления',
                                      onPressed: () => _open(c, 'Уведомления'),
                                      icon: const Icon(
                                        Icons.notifications_none_rounded,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const CloseButton(color: Colors.white),
                                  ],
                                ),
                                const SizedBox(height: 50),
                                Row(
                                  children: [
                                    _avatar(c, m, 58),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _name(
                                        c,
                                        m,
                                        profile: true,
                                        coins: widget.coins,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 22),
                        child: Column(
                          children: [
                            if (_known(m)) ...[
                              _progress(
                                c,
                                m,
                                profile: true,
                                coins: widget.coins,
                              ),
                              _gap,
                            ],
                            _rounds(c, _library),
                            _gap,
                            Text(
                              'В списке · ${widget.saved}    История · ${widget.history}',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: _ice(c)),
                            ),
                            _gap,
                            _reward(c),
                            _gap,
                            Material(
                              color: Colors.transparent,
                              child: Theme(
                                data: Theme.of(
                                  c,
                                ).copyWith(dividerColor: Colors.transparent),
                                child: Column(
                                  children: [
                                    for (final g in _groups.take(3))
                                      ExpansionTile(
                                        key: PageStorageKey('side-${g.$1}'),
                                        dense: true,
                                        tilePadding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        leading: _icon(c, g.$3),
                                        title: Text(
                                          g.$1,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Text(
                                          g.$2,
                                          style: TextStyle(
                                            color: _ice(c),
                                            fontSize: 12,
                                          ),
                                        ),
                                        children: [
                                          for (final e in g.$4.entries)
                                            if (![
                                              'Обои',
                                              'Квесты',
                                              'Косметика',
                                            ].contains(e.key))
                                              ListTile(
                                                dense: true,
                                                title: Text(e.key),
                                                leading: Icon(e.value),
                                                onTap: () => _open(c, e.key),
                                              ),
                                        ],
                                      ),
                                    Divider(
                                      color: _ice(c).withValues(alpha: .18),
                                      indent: 14,
                                      endIndent: 14,
                                    ),
                                    if (m['nick'] != null)
                                      _line(
                                        c,
                                        'Редактировать',
                                        'Ник, аватар и титул',
                                        Icons.edit_outlined,
                                        action: 'Косметика',
                                      ),
                                    _line(
                                      c,
                                      'Квесты',
                                      'Задания и прогресс',
                                      Icons.flag_outlined,
                                    ),
                                    _line(
                                      c,
                                      'Уведомления',
                                      'События и новые серии',
                                      Icons.notifications_none,
                                    ),
                                    _line(
                                      c,
                                      m['nick'] == null ? 'Войти' : 'Аккаунт',
                                      'Вход и синхронизация',
                                      Icons.manage_accounts_outlined,
                                      action: 'Аккаунт',
                                    ),
                                    _line(
                                      c,
                                      'Настройки',
                                      'Тема и оформление',
                                      Icons.tune_rounded,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            _gap,
                            _signature(c),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              snowOnly: true,
              profile: true,
            ),
          ),
        ),
      ),
    ),
  );
}

class _Peaks extends CustomPainter {
  const _Peaks();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = 140.0;
    final p = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xff102456), Color(0xff489ddd), Color(0xffdefaff)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, p);
    p.shader = null;
    const _Lights().paint(canvas, Size(w, 100));
    final moon = Offset(w * .32, 42);
    canvas.drawCircle(moon, 31, p..color = const Color(0x339eefff));
    canvas.drawCircle(moon, 22, p..color = const Color(0xffeafcff));
    for (int i = 0; i < 35; i++) {
      canvas.drawCircle(
        Offset(w * ((i * .618) % 1), 8 + i * 43 % 80.0),
        i % 3 * .4 + .5,
        p,
      );
    }
    for (final (x, y, color) in [
      (.48, 74.0, 0xff588fc4),
      (.75, 55.0, 0xff315b9e),
      (.13, 80.0, 0xff23497d),
      (.96, 98.0, 0xff163765),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(w * x, y)
          ..lineTo(w * x + 135, h)
          ..lineTo(w * x - 135, h)
          ..close(),
        p..color = Color(color),
      );
      canvas.save();
      canvas.translate(w * x, y);
      canvas.scale(135 / (h - y), 1);
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(26, 26)
          ..lineTo(9, 19)
          ..lineTo(4, 30)
          ..lineTo(-6, 16)
          ..lineTo(-24, 24)
          ..close(),
        p..color = const Color(0xffd9f6ff),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Peaks oldDelegate) => false;
}

class _Chest extends CustomPainter {
  const _Chest();
  @override
  void paint(Canvas c, Size size) {
    final p = Paint();
    void box(double x, double y, double w, double h, double r, int color) =>
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          p..color = Color(color),
        );
    c.drawCircle(const Offset(31, 25), 25, p..color = const Color(0x5045ccff));
    box(7, 10, 50, 36, 8, 0xff3268bc);
    box(12, 11, 5, 34, 2, 0xff86dfff);
    box(46, 11, 5, 34, 2, 0xff86dfff);
    box(5, 23, 54, 4, 2, 0xff9decff);
    box(5, 7, 54, 10, 5, 0xfff5fbff);
    box(14, 12, 6, 9, 3, 0xfff5fbff);
    box(26, 20, 12, 13, 4, 0xffffd166);
    box(30, 24, 4, 6, 2, 0xff203c71);
  }

  @override
  bool shouldRepaint(_Chest oldDelegate) => false;
}

class _Lights extends CustomPainter {
  const _Lights();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0x0061c8ff),
          Color(0x5065ffdc),
          Color(0x367d8aff),
          Color(0x007d8aff),
        ],
      ).createShader(Offset.zero & size);
    for (final f in [.0, .16]) {
      canvas.drawPath(
        Path()
          ..moveTo(0, h * (.72 + f))
          ..cubicTo(w * .38, h * (.04 + f), w * .51, h * (1.1 - f), w, h * .06)
          ..cubicTo(w * .53, h * (.65 - f), w * .42, -h * .1, 0, h * .72)
          ..close(),
        paint,
      );
    }
    paint.shader = null;
    paint.color = const Color(0x99b3efff);
    for (final x in [.14, .56, .69, .92]) {
      final center = Offset(w * x, h * ((x * 7) % 1));
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy - 5)
          ..relativeLineTo(1, 4)
          ..relativeLineTo(3, 1)
          ..relativeLineTo(-3, 1)
          ..relativeLineTo(-1, 4)
          ..relativeLineTo(-1, -4)
          ..relativeLineTo(-3, -1)
          ..relativeLineTo(3, -1)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Lights oldDelegate) => false;
}

Widget _signature(BuildContext c) => CustomPaint(
  painter: const _Lights(),
  child: Column(
    children: [
      const TickerMode(enabled: false, child: LuxPet(size: 54)),
      FittedBox(fit: BoxFit.scaleDown, child: luxWordmark(c)),
      Text('Твой уголок аниме', style: TextStyle(fontSize: 13, color: _ice(c))),
    ],
  ),
);

class _Shortcuts extends StatefulWidget {
  final List<String>? pins;
  final ValueChanged<List<String>>? onSave;
  const _Shortcuts(this.pins, this.onSave);
  @override
  State<_Shortcuts> createState() => _ShortcutsState();
}

class _ShortcutsState extends State<_Shortcuts> {
  static final options = <String, IconData>{
    ..._quick,
    for (final group in _groups) ...group.$4,
    'Топ зрителей': Icons.leaderboard_outlined,
    'Настройки': Icons.tune_rounded,
    'Уведомления': Icons.notifications_none,
  };
  late List<String> selected = {
    ...?widget.pins?.where(options.containsKey),
    ..._quick.keys,
  }.take(4).toList();

  Future<void> edit() async {
    final draft = [...selected];
    final result = await showDialog<List<String>>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          title: Text('Быстрый доступ · ${draft.length}/4'),
          scrollable: true,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Сними отметку и выбери другую кнопку. Цифры показывают порядок в меню.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final name in options.keys)
                    FilterChip(
                      selected: draft.contains(name),
                      showCheckmark: false,
                      avatar: draft.contains(name)
                          ? CircleAvatar(
                              child: Text('${draft.indexOf(name) + 1}'),
                            )
                          : null,
                      label: Text(name),
                      onSelected: !draft.contains(name) && draft.length == 4
                          ? null
                          : (add) => update(() {
                              if (add) {
                                draft.add(name);
                              } else {
                                draft.remove(name);
                              }
                            }),
                    ),
                ],
              ),
              TextButton.icon(
                icon: const Icon(Icons.restart_alt),
                onPressed: () => update(() {
                  draft
                    ..clear()
                    ..addAll(_quick.keys);
                }),
                label: const Text('По умолчанию'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: draft.length == 4
                  ? () => Navigator.pop(dialog, draft)
                  : null,
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() => selected = result);
    widget.onSave?.call(result);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          const Expanded(
            child: Text(
              'Быстрый доступ',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          IconButton(
            tooltip: 'Настроить кнопки',
            onPressed: edit,
            icon: Icon(Icons.edit_outlined, color: _ice(context), size: 20),
          ),
        ],
      ),
      _rounds(context, {for (final key in selected) key: options[key]!}),
    ],
  );
}

class _Forest extends CustomPainter {
  final bool light;
  const _Forest(this.light);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = light ? const Color(0x261f69ad) : const Color(0x32beefff);
    final w = size.width, h = size.height;
    for (final (x, k) in [
      (w - 50, .36),
      (w - 36, .55),
      (w - 19, .75),
      (w - 6, .44),
    ]) {
      for (int i = 0; i < 3; i++) {
        final peak = h + 9 - h * k * (1 - i * .24), half = k * (8 + i * 5);
        canvas.drawPath(
          Path()
            ..moveTo(x, peak)
            ..relativeLineTo(half, h * k * .52)
            ..relativeLineTo(-2 * half, 0)
            ..close(),
          p,
        );
      }
    }
    canvas.drawPath(
      Path()
        ..moveTo(w - 96, h + 12)
        ..quadraticBezierTo(w - 48, h - 5, w, h + 7)
        ..lineTo(w, h + 12)
        ..close(),
      p,
    );
  }

  @override
  bool shouldRepaint(_Forest oldDelegate) => oldDelegate.light != light;
}
