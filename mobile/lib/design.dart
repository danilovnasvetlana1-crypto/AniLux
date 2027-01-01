import 'dart:ui' show ImageFilter;
import 'package:flutter/services.dart';
import 'artwork.dart';
import 'package:flutter/material.dart';
import 'mascot.dart';
import 'catalog.dart';
part 'frost.dart';

const coral = Color(0xffff777c),
    purple = Color(0xffb53959),
    lilac = Color(0xffffa3a4),
    bg = Color(0xff070b16),
    panel = Color(0xff121e36),
    muted = Color(0xffa8b8d5);
const heading = TextStyle(fontFamily: 'Dela', fontSize: 18, height: 1.25);
const caption = TextStyle(fontFamily: 'Mono', fontSize: 11, color: muted);
final theme = ThemeData(
  brightness: Brightness.dark,
  fontFamily: 'Outfit',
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
    ),
  ),
  listTileTheme: const ListTileThemeData(iconColor: lilac),
  chipTheme: ChipThemeData(
    selectedColor: const Color(0xff71314b),
    backgroundColor: panel,
    side: const BorderSide(color: Colors.white12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    focusedBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: coral),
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
          const LuxPet(),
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
  const Poster(
    this.item,
    this.saved,
    this.open, {
    this.onSave,
    this.onShelf = false,
    super.key,
  });
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: open,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Stack(
              fit: StackFit.expand,
              children: [
                cover(item),
                if ((item['score'] ?? 0) > 0)
                  Positioned(
                    left: 6,
                    top: 6,
                    child: box(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, color: gold, size: 14),
                          const SizedBox(width: 3),
                          Text(
                            item["score"].toStringAsFixed(1),
                            style: caption.copyWith(
                              color: gold,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      color: Colors.black87,
                      pad: 5,
                      radius: 9,
                    ),
                  ),
                if (onSave != null)
                  Positioned(
                    right: 4,
                    bottom: 5,
                    child: Semantics(
                      button: true,
                      label: saved ? 'Удалить из списка' : 'Добавить в список',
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
        SizedBox(height: onShelf ? 21 : 8),
        SizedBox(
          height: 35,
          child: Text(
            item['title'],
            style: const TextStyle(
              fontSize: 13,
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
                  [
                    item['year'],
                    item['format'],
                  ].whereType<String>().where((v) => v.isNotEmpty).join(' · '),
                  style: caption,
                ),
              ),
            ),
            if (item['ongoing'] == true)
              const Icon(Icons.circle, size: 7, color: Color(0xff63efc3)),
          ],
        ),
      ],
    ),
  );
}

const gold = Color(0xffffc419);
Widget box(
  Widget child, {
  VoidCallback? tap,
  Color color = panel,
  double radius = 20,
  double pad = 12,
}) => Material(
  color: color,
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
  final bool favorite;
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
    required this.saved,
  });
  @override
  Widget build(BuildContext context) {
    final status =
        item['statusLabel'] ?? (item['ongoing'] == true ? 'Онгоинг' : null);
    final dot = status == 'Онгоинг'
        ? const Color(0xff42e8b4)
        : status == 'Не вышел'
        ? const Color(0xffbd97ff)
        : ice;
    final count = item['episodeCount'];
    return GestureDetector(
      onTap: open,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (heroTag == null)
            cover(item)
          else
            Hero(tag: heroTag!, child: cover(item)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x00070b16),
                  Color(0x14070b16),
                  Color(0xc2091022),
                  Color(0xff0b1429),
                ],
                stops: [0, .32, .7, 1],
              ),
            ),
          ),
          Positioned(
            left: 15,
            right: 15,
            bottom: 17,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleOnly(item),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: heading.copyWith(
                    fontSize: 27,
                    height: 1.12,
                    letterSpacing: -.45,
                    shadows: const [
                      Shadow(color: Colors.black, blurRadius: 13),
                    ],
                  ),
                ),
                if (genresLabel(item).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: iceText(
                      genresLabel(item),
                      const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 13,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if ((item['score'] ?? 0) > 0)
                      Text(
                        '★ ${item["score"]}',
                        style: caption.copyWith(
                          color: gold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    if (count != null)
                      Text(
                        '$count сер.',
                        style: caption.copyWith(color: Colors.white),
                      ),
                    if ((item['format'] ?? '') != '')
                      Text(item['format'], style: caption),
                    if (status != null)
                      Text('● $status', style: caption.copyWith(color: dot)),
                  ],
                ),
                const SizedBox(height: 17),
                Row(
                  children: [
                    Expanded(
                      child: GlassAction(
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 7),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.play_arrow_rounded, size: 25),
                                SizedBox(width: 6),
                                Text(
                                  'Смотреть',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        watch ?? open,
                        'Смотреть',
                        primary: true,
                      ),
                    ),
                    if (onFavorite != null) ...[
                      const SizedBox(width: 7),
                      GlassAction(
                        Icon(
                          favorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          key: ValueKey(favorite),
                          color: favorite
                              ? const Color(0xffff527d)
                              : Colors.white,
                        ),
                        () {
                          HapticFeedback.selectionClick();
                          onFavorite!();
                        },
                        favorite ? 'Убрать из избранного' : 'В избранное',
                        active: favorite,
                        tint: const Color(0xffff527d),
                      ),
                    ],
                    const SizedBox(width: 7),
                    GlassAction(
                      Icon(
                        saved ? Icons.check_rounded : Icons.add_rounded,
                        key: ValueKey(saved),
                      ),
                      save,
                      saved ? 'Удалить из списка' : 'Добавить в список',
                      active: saved,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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
              trailing: Text(
                '★ ${row['score']}',
                style: caption.copyWith(color: gold),
              ),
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
    const labels = ['Главная', 'Каталог', 'Список', 'Квесты', 'Профиль'];
    const icons = [
      Icons.home_rounded,
      Icons.explore_rounded,
      Icons.bookmarks_rounded,
      Icons.emoji_events_rounded,
      Icons.person_rounded,
    ];
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 5, 12, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0x375dbaff)),
                gradient: const LinearGradient(
                  colors: [Color(0xeb152540), Color(0xef0d152b)],
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedAlign(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment(tab / 2 - 1, 0),
                      child: FractionallySizedBox(
                        widthFactor: .2,
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(21),
                            border: Border.all(color: const Color(0xff5aaeff)),
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xff2057a4), Color(0xff0a1d40)],
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x883780ff),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (final (i, name) in labels.indexed)
                        Expanded(
                          child: Semantics(
                            selected: i == tab,
                            button: true,
                            child: Material(
                              type: MaterialType.transparency,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(21),
                                onTap: () => select(i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 9,
                                    horizontal: 3,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        icons[i],
                                        size: 22,
                                        color: i == tab ? ice : muted,
                                        shadows: i == tab
                                            ? const [
                                                Shadow(
                                                  color: Color(0xff459aff),
                                                  blurRadius: 10,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      const SizedBox(height: 4),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          name,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: i == tab
                                                ? Colors.white
                                                : muted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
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
      const Icon(
        Icons.auto_awesome_rounded,
        size: 19,
        color: Color(0xff98dcff),
        shadows: [
          Shadow(color: Color(0xff167cff), blurRadius: 13),
          Shadow(color: Color(0xff167cff), blurRadius: 6),
        ],
      ),
      const SizedBox(width: 8),
      Flexible(child: Text(text, style: heading)),
    ],
  );
}
