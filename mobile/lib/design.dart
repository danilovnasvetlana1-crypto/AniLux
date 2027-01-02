import 'package:flutter/services.dart';
import 'artwork.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/material.dart';
import 'mascot.dart';
import 'catalog.dart';
part 'frost.dart';
part 'aurora.dart';

const coral = Color(0xffff777c),
    purple = Aurora.royal,
    lilac = Aurora.light,
    bg = Aurora.sky,
    panel = Aurora.surface,
    muted = Aurora.secondary;
const heading = TextStyle(
  fontFamily: 'Manrope',
  fontWeight: FontWeight.w700,
  fontSize: 21,
  height: 1.25,
);
const dayInk = Color(0xff173a60);
const dayAccent = Color(0xff125895);
Color get accentInk => snowDay.value ? dayAccent : ice;
const caption = TextStyle(
  fontFamily: 'Manrope',
  fontSize: 13,
  fontWeight: FontWeight.w500,
  color: muted,
);
TextStyle get secondaryLabel =>
    snowDay.value ? caption.copyWith(color: const Color(0xff405e78)) : caption;
final snowDay = ValueNotifier(false);

class FrostTransitions extends PageTransitionsBuilder {
  @override
  Duration get transitionDuration =>
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations
      ? Duration.zero
      : const Duration(milliseconds: 240);
  @override
  Duration get reverseTransitionDuration => transitionDuration;
  const FrostTransitions();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FrostReveal(animation, child, route: true);
  }
}

final transitions = PageTransitionsTheme(
  builders: {
    for (final platform in TargetPlatform.values)
      platform: const FrostTransitions(),
  },
);
Widget pressLayer(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) => AnimatedScale(
  scale: states.contains(WidgetState.pressed) ? .94 : 1,
  duration: MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 220),
  curve: states.contains(WidgetState.pressed)
      ? Curves.easeOut
      : Curves.easeOutBack,
  child: child,
);

const pressStyle = ButtonStyle(foregroundBuilder: pressLayer);
final dayTheme = ThemeData(
  pageTransitionsTheme: transitions,
  iconButtonTheme: const IconButtonThemeData(style: pressStyle),
  outlinedButtonTheme: const OutlinedButtonThemeData(style: pressStyle),
  textButtonTheme: const TextButtonThemeData(style: pressStyle),
  fontFamily: 'Manrope',
  filledButtonTheme: const FilledButtonThemeData(style: pressStyle),
  brightness: Brightness.light,
  colorScheme: const ColorScheme.light(
    primary: Color(0xff1459a8),
    secondary: Color(0xff126097),
    surface: Color(0xfff6fbff),
    onSurface: Color(0xff102d50),
  ),
  scaffoldBackgroundColor: const Color(0xffeef7ff),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xffeef7ff),
    foregroundColor: Color(0xff112d52),
    surfaceTintColor: Colors.transparent,
  ),
  chipTheme: ChipThemeData(
    backgroundColor: Colors.white,
    selectedColor: const Color(0xffc4e7ff),
    side: BorderSide.none,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
  ),
);
final theme = ThemeData(
  pageTransitionsTheme: transitions,
  iconButtonTheme: const IconButtonThemeData(style: pressStyle),
  outlinedButtonTheme: const OutlinedButtonThemeData(style: pressStyle),
  textButtonTheme: const TextButtonThemeData(style: pressStyle),
  brightness: Brightness.dark,
  fontFamily: 'Manrope',
  scaffoldBackgroundColor: bg,
  colorScheme: const ColorScheme.dark(
    primary: lilac,
    secondary: Color(0xffaca2ff),
    surface: panel,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: bg,
    centerTitle: false,
    titleTextStyle: heading,
    surfaceTintColor: Colors.transparent,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: purple,
      foregroundColor: Colors.white,
      minimumSize: const Size(48, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ).merge(pressStyle),
  ),
  listTileTheme: const ListTileThemeData(iconColor: lilac),
  chipTheme: ChipThemeData(
    selectedColor: const Color(0xff214778),
    backgroundColor: panel,
    side: const BorderSide(color: Colors.white12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    focusedBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: ice, width: 1.4),
      borderRadius: BorderRadius.circular(16),
    ),
    fillColor: panel,
    enabledBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Colors.white12),
      borderRadius: BorderRadius.circular(16),
    ),
  ),
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: Color(0xff0c0c13),
    selectedItemColor: purple,
    unselectedItemColor: muted,
    type: BottomNavigationBarType.fixed,
    selectedLabelStyle: TextStyle(fontSize: 11),
    unselectedLabelStyle: TextStyle(fontSize: 11),
  ),
);

class Notice extends StatelessWidget {
  final String asset, message;
  final Widget? button;
  const Notice(this.asset, this.message, {super.key, this.button});
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const LuxPet(alternate: true),
          Text(message, style: heading, textAlign: TextAlign.center),
          if (button != null)
            Padding(padding: const EdgeInsets.only(top: 18), child: button),
        ],
      ),
    ),
  );
}

Widget cover(Json item) =>
    Artwork(item, key: ValueKey((item['key'], item['photo'])));

class Poster extends StatelessWidget {
  final Json item;
  final bool saved;
  final VoidCallback open;
  final VoidCallback? onSave;
  final bool onShelf;
  final String? heroTag;
  const Poster(
    this.item,
    this.saved,
    this.open, {
    this.onSave,
    this.onShelf = false,
    this.heroTag,
    super.key,
  });
  @override
  Widget build(BuildContext context) => PosterPress(
    InkWell(
      onTap: open,
      onLongPress: () => showModalBottomSheet(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(titleOnly(item)),
                leading: const Icon(Icons.info_outline),
                onTap: () {
                  Navigator.pop(c);
                  open();
                },
              ),
              if (onSave != null)
                ListTile(
                  title: Text(saved ? 'Убрать из списка' : 'В список'),
                  leading: const Icon(Icons.bookmark_outline),
                  onTap: () {
                    Navigator.pop(c);
                    onSave!();
                  },
                ),
            ],
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  heroTag == null
                      ? cover(item)
                      : posterFlight(
                          context,
                          tag: heroTag!,
                          child: cover(item),
                        ),
                  if ((item['score'] ?? 0) > 0)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: FrostRating(item['score']),
                    ),
                  if (item['ongoing'] == true)
                    const Positioned(
                      left: 7,
                      bottom: 12,
                      child: Tooltip(
                        message: 'Онгоинг',
                        child: Icon(Icons.circle, size: 10, color: ice),
                      ),
                    ),
                  if (onSave != null)
                    Positioned(
                      right: 4,
                      bottom: 5,
                      child: Semantics(
                        button: true,
                        label: saved
                            ? 'Удалить из списка'
                            : 'Добавить в список',
                        child: GestureDetector(
                          onTap: onSave,
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: CircleAvatar(
                              radius: 15,
                              backgroundColor: saved
                                  ? const Color(0xff1759cb)
                                  : Colors.black87,
                              child: Icon(
                                saved ? Icons.check_rounded : Icons.add_rounded,
                                size: 21,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: 8),
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(39),
            child: Text(
              titleOnly(item),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    [item['year'], item['format']]
                        .whereType<String>()
                        .where((v) => v.isNotEmpty)
                        .join(' · '),
                    style: secondaryLabel,
                  ),
                ),
              ),
              if (item['ongoing'] == true)
                const Icon(Icons.circle, size: 7, color: Color(0xff63efc3)),
            ],
          ),
        ],
      ),
    ),
  );
}

const gold = Color(0xffffd166);
Widget box(
  Widget child, {
  VoidCallback? tap,
  Color color = panel,
  double radius = 20,
  double pad = 12,
}) => Builder(
  builder: (context) {
    final light = Theme.of(context).brightness == Brightness.light;
    return Material(
      color: light && color == panel ? Colors.white : color,
      textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color:
            light &&
                color != panel &&
                color.a > .65 &&
                color.computeLuminance() < .3
            ? Colors.white
            : null,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: const BorderSide(color: Colors.white10),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: tap,
        child: Padding(padding: EdgeInsets.all(pad), child: child),
      ),
    );
  },
);
Widget pill(
  String label, {
  IconData? icon,
  VoidCallback? tap,
  bool active = false,
}) => box(
  Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[Icon(icon, size: 15), const SizedBox(width: 6)],
      Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    ],
  ),
  tap: tap,
  radius: 30,
  pad: 10,
  color: active ? purple : panel,
);

class Feature extends StatelessWidget {
  final Json item;
  final VoidCallback open, save;
  final VoidCallback? watch, onFavorite;
  final bool favorite, resume;
  final bool saved;
  final String? heroTag;
  const Feature(
    this.item, {
    super.key,
    required this.open,
    required this.save,
    this.heroTag,
    this.watch,
    this.onFavorite,
    this.favorite = false,
    this.resume = false,
    required this.saved,
  });
  @override
  Widget build(BuildContext context) {
    final d =
        context.dependOnInheritedWidgetOfExactType<_Parallax>()?.shift ?? 0;
    final name = titleOnly(item);

    final desc = (item['info'] ?? '')
        .toString()
        .replaceAll(RegExp(r'\[[^\]]*\]|<[^>]*>'), '')
        .trim();
    final poster = Artwork(item, banner: true, key: ValueKey(item['key']));
    return PosterPress(
      GestureDetector(
        onTap: open,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Transform.translate(
              offset: Offset(d * 42, 0),
              child: heroTag == null
                  ? poster
                  : posterFlight(context, tag: heroTag!, child: poster),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: snowDay.value
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, .22, .44, .67, 1],
                        colors: [
                          Color(0xffeef7ff),
                          Color(0x18eef7ff),
                          Color(0x95070d1b),
                          Color(0xe607162c),
                          Color(0xff173a60),
                        ],
                      )
                    : Aurora.mist,
              ),
            ),
            PosterLight(item),
            Positioned(
              left: Aurora.inset,
              right: Aurora.inset,
              bottom: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: Aurora.title.copyWith(
                      color: Colors.white,

                      fontSize: name.length > 40
                          ? 24
                          : name.length > 24
                          ? 28
                          : 33,
                    ),
                  ),

                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if ((item['score'] ?? 0) > 0) FrostRating(item['score']),
                      if ((item['year'] ?? '') != '')
                        Text(item['year'], style: caption),
                      if (episodeLabel(item) case final String label)
                        Text(label, style: caption),
                      if (item['statusLabel'] != null)
                        Text(
                          item['statusLabel'],
                          style: caption.copyWith(color: ice),
                        ),
                    ],
                  ),
                  if (genresLabel(item).isNotEmpty)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final g
                              in (item['genres'] as List? ?? [])
                                  .whereType<String>()
                                  .take(3))
                            Padding(
                              padding: const EdgeInsets.only(right: 6, top: 6),
                              child: box(
                                Text(g, style: caption.copyWith(color: ice)),
                                color: Colors.white10,
                                pad: 6,
                                radius: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (MediaQuery.sizeOf(context).height >= 735 &&
                      desc.isNotEmpty &&
                      MediaQuery.textScalerOf(context).scale(14) <= 17)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xffcfdbed),
                        ),
                      ),
                    ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: GlassAction(
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.play_arrow_rounded),
                                  SizedBox(width: 4),
                                  Text(
                                    resume ? 'Продолжить' : 'Смотреть',
                                    style: Aurora.button,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          watch ?? open,
                          resume ? 'Продолжить' : 'Смотреть',
                          primary: true,
                        ),
                      ),
                      if (onFavorite != null) ...[
                        const SizedBox(width: 5),
                        GlassAction(
                          Icon(
                            favorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            key: ValueKey(favorite),
                            color: favorite ? coral : Colors.white,
                          ),
                          () {
                            HapticFeedback.selectionClick();
                            onFavorite!();
                          },
                          favorite ? 'Убрать из избранного' : 'В избранное',
                          size: 48,
                          active: favorite,
                        ),
                      ],
                      const SizedBox(width: 5),
                      GlassAction(
                        Icon(
                          saved ? Icons.check_rounded : Icons.add_rounded,
                          key: ValueKey(saved),
                        ),
                        save,
                        saved ? 'Из списка' : 'В список',
                        size: 48,
                        active: saved,
                      ),
                      const SizedBox(width: 5),
                      GlassAction(
                        const Icon(Icons.info_outline_rounded),
                        open,
                        'Подробнее',
                        size: 48,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Ranking extends StatefulWidget {
  final List<Json> rows;
  final ValueChanged<Json> open;
  const Ranking(this.rows, this.open, {super.key});
  @override
  State<Ranking> createState() => _Ranking();
}

class _Ranking extends State<Ranking> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    final sorted = widget.rows.where((e) => e['score'] > 0).toList()
      ..sort((a, b) => b['score'].compareTo(a['score']));
    return box(
      Column(
        children: [
          for (final (i, row)
              in sorted.take(expanded ? sorted.length : 5).indexed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => widget.open(row),
              leading: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${i + 1}',
                    style: i == 0 ? heading.copyWith(color: lilac) : caption,
                  ),
                  const SizedBox(width: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(width: 34, height: 50, child: cover(row)),
                  ),
                ],
              ),
              title: Text(
                row['title'],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: LinearProgressIndicator(
                value: (row['score'] / 10).clamp(0.0, 1.0),
                color: i == 0 ? purple : muted,
              ),
              trailing: FrostRating(row['score']),
            ),
          if (sorted.length > 5)
            TextButton(
              onPressed: () => setState(() => expanded = !expanded),
              child: Text(expanded ? 'Свернуть' : 'Полная таблица'),
            ),
        ],
      ),
    );
  }
}

class LuxBar extends StatelessWidget {
  final int tab;
  final ValueChanged<int> select;
  const LuxBar(this.tab, this.select, {super.key});
  @override
  Widget build(BuildContext context) {
    const labels = ['Главная', 'Каталог', 'Расписание', 'Мой список', 'Меню'];
    const icons = [
      Icons.home_rounded,
      Icons.explore_rounded,
      Icons.calendar_month_rounded,
      Icons.bookmarks_rounded,
      Icons.ac_unit_rounded,
    ];
    const ids = [0, 1, 5, 2, 4];
    final light = Theme.of(context).brightness == Brightness.light;
    final motion = !MediaQuery.disableAnimationsOf(context);
    final duration = motion ? const Duration(milliseconds: 330) : Duration.zero;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(9, 4, 9, 7),
      child: SizedBox(
        height: 82,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 64,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(34),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(34),
                    border: Border.all(color: const Color(0x555fbbff)),
                    gradient: light
                        ? const LinearGradient(
                            colors: [Color(0xf5effaff), Color(0xf2c9e6ff)],
                          )
                        : const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xed264d79),
                              Color(0xef123058),
                              Color(0xee204b77),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              left: 9,
              right: 9,
              child: Row(
                children: [
                  for (final i in const [0, 1, 4, 3, 2])
                    Expanded(
                      child: Semantics(
                        selected: tab == ids[i],
                        button: true,
                        child: InkResponse(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            select(ids[i]);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              AnimatedContainer(
                                duration: duration,
                                curve: Curves.easeOutCubic,
                                width: i == 4 ? 50 : 39,
                                height: i == 4 ? 50 : 31,
                                decoration: BoxDecoration(
                                  shape: i == 4
                                      ? BoxShape.circle
                                      : BoxShape.rectangle,
                                  borderRadius: i == 4
                                      ? null
                                      : BorderRadius.circular(18),
                                  gradient: i == 4
                                      ? const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            Color(0xffc2f9ff),
                                            Color(0xff569eff),
                                          ],
                                        )
                                      : null,
                                  color: i == 4
                                      ? null
                                      : tab == ids[i]
                                      ? const Color(0x553ea7fb)
                                      : Colors.transparent,
                                  boxShadow: tab == ids[i]
                                      ? const [
                                          BoxShadow(
                                            blurRadius: 15,
                                            color: Color(0x8840baff),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: AnimatedScale(
                                  duration: duration,
                                  scale: tab == ids[i] ? 1.12 : 1,
                                  child: Icon(
                                    icons[i],
                                    size: i == 4 ? 27 : 21,
                                    color: i == 4
                                        ? const Color(0xff0b2042)
                                        : tab == ids[i]
                                        ? (light ? dayAccent : ice)
                                        : (light ? dayInk : muted),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              SizedBox(
                                height: 17,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      labels[i],
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: tab == ids[i]
                                            ? (light ? dayAccent : ice)
                                            : (light ? dayInk : muted),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SparkTitle extends StatelessWidget {
  final String text;
  const SparkTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Flake(22, branch: true),
      const SizedBox(width: 8),
      Flexible(child: Text(text, style: heading)),
    ],
  );
}

/// Listen without competing with taps, bookmarks or long-press previews.
class PosterPress extends StatefulWidget {
  final Widget child;
  const PosterPress(this.child, {super.key});
  @override
  State<PosterPress> createState() => _PosterPressState();
}

class _PosterPressState extends State<PosterPress>
    with SingleTickerProviderStateMixin {
  late final press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 85),
    reverseDuration: const Duration(milliseconds: 125),
  );
  late final scale = Tween<double>(begin: 1, end: .965).animate(press);
  Offset? start;
  @override
  void dispose() {
    press.dispose();
    super.dispose();
  }

  void release() {
    start = null;
    press.reverse();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return Listener(
      onPointerDown: (e) {
        start = e.position;
        press.forward();
      },
      onPointerMove: (e) {
        if (start != null && (e.position - start!).distanceSquared > 100)
          release();
      },
      onPointerUp: (_) => release(),
      onPointerCancel: (_) => release(),
      child: ScaleTransition(scale: scale, child: widget.child),
    );
  }
}

// Tint the surface directly. Never composite a translucent page texture.
class FrostReveal extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;
  final bool route;
  const FrostReveal(
    this.animation,
    this.child, {
    this.route = false,
    super.key,
  });
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    child: RepaintBoundary(child: child),
    builder: (context, page) {
      final t = animation.value;
      final color = Theme.of(context).scaffoldBackgroundColor;
      final amount = ((t - .5) * 2).clamp(0.0, 1.0);
      return Stack(
        fit: StackFit.expand,
        children: [
          if (route)
            ColoredBox(color: color.withValues(alpha: (2 * t).clamp(0.0, 1.0))),
          Offstage(
            offstage: t <= .5,
            child: IgnorePointer(
              ignoring: t < .6,
              child: Transform.translate(
                offset: Offset(12 * (1 - amount), 0),
                child: page,
              ),
            ),
          ),
          if (t > .5 && t < 1)
            IgnorePointer(
              child: ColoredBox(color: color.withValues(alpha: 1 - amount)),
            ),
        ],
      );
    },
  );
}

Widget posterFlight(
  BuildContext context, {
  required Object tag,
  required Widget child,
}) {
  final screen = Offset.zero & MediaQuery.sizeOf(context);
  return Hero(
    tag: tag,
    createRectTween: (a, b) => _PosterFlight(a!, b!, screen),
    child: child,
  );
}

class _PosterFlight extends RectTween {
  final Rect screen;
  _PosterFlight(Rect a, Rect b, this.screen) : super(begin: a, end: b);
  @override
  Rect lerp(double t) {
    final mid = begin!.width > end!.width ? .37 : .63;
    return t < mid
        ? Rect.lerp(begin, screen, Curves.easeInOut.transform(t / mid))!
        : Rect.lerp(
            screen,
            end,
            Curves.easeInOut.transform(((t - mid) / (1 - mid)).clamp(0.0, 1.0)),
          )!;
  }
}
