import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'catalog.dart';

const purple = Color(0xff7c4dff),
    lilac = Color(0xffbc9dff),
    bg = Color(0xff09090e),
    panel = Color(0xff15151d),
    muted = Color(0xffaaa7bd);
const heading = TextStyle(fontFamily: 'Dela', fontSize: 18, height: 1.25);
const caption = TextStyle(fontFamily: 'Mono', fontSize: 11, color: muted);
final theme = ThemeData(
  brightness: Brightness.dark,
  fontFamily: 'Outfit',
  scaffoldBackgroundColor: bg,
  colorScheme: const ColorScheme.dark(
    primary: lilac,
    secondary: lilac,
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
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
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
          SvgPicture.asset('assets/$asset.svg', width: 164, height: 164),
          Text(message, style: heading, textAlign: TextAlign.center),
          if (button != null)
            Padding(padding: const EdgeInsets.only(top: 18), child: button),
        ],
      ),
    ),
  );
}

Widget cover(Json item) => Image.network(
  item['photo'],
  fit: BoxFit.cover,
  errorBuilder: (_, e, t) => ColoredBox(
    color: panel,
    child: Center(child: Image.asset('assets/animeon_icon.png', width: 56)),
  ),
);

class Poster extends StatelessWidget {
  final Json item;
  final bool saved;
  final VoidCallback open;
  const Poster(this.item, this.saved, this.open, {super.key});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: open,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Stack(
              fit: StackFit.expand,
              children: [
                cover(item),
                if (saved)
                  const Positioned(
                    right: 4,
                    top: 4,
                    child: Icon(Icons.bookmark, color: lilac),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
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
            if ((item['score'] ?? 0) > 0)
              Text(
                ' ★ ${item["score"].toStringAsFixed(1)}',
                style: caption.copyWith(color: gold),
              ),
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
  double radius = 14,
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
  final bool saved;
  const Feature(
    this.item, {
    super.key,
    required this.open,
    required this.save,
    required this.saved,
  });
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: open,
    child: Stack(
      fit: StackFit.expand,
      children: [
        cover(item),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black54,
                Colors.transparent,
                Colors.black54,
                bg,
                bg,
              ],
              stops: [0, .24, .55, .82, 1],
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              box(
                Text(
                  '${item["ongoing"] == true ? "● ОНГОИНГ" : "● " + item["source"]}   │   РЕКОМЕНДУЕМ',
                  style: caption.copyWith(
                    fontSize: 9,
                    letterSpacing: 1.2,
                    color: Colors.white,
                  ),
                ),
                pad: 6,
                color: Colors.black54,
              ),
              const SizedBox(height: 10),
              Text(
                item['title'],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: heading.copyWith(fontSize: 28, height: 1.08),
              ),
              if (item['alt'] != null)
                Text(
                  item['alt'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: caption,
                ),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (item['score'] > 0)
                    Text(
                      '★ ${item["score"]}   ',
                      style: caption.copyWith(color: gold),
                    ),
                  Text(
                    '${item["year"]}  ·  ${item["format"]}   ',
                    style: caption,
                  ),
                  box(
                    Text(item['source'], style: caption.copyWith(color: lilac)),
                    pad: 4,
                    radius: 6,
                    color: const Color(0xff211636),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [Color(0xff8865ff), Color(0xff6541ed)],
                        ),
                        boxShadow: const [
                          BoxShadow(color: Color(0x447c4dff), blurRadius: 20),
                        ],
                      ),
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          minimumSize: const Size(48, 54),
                        ),
                        onPressed: open,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text(
                          'Смотреть',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  box(
                    Icon(
                      saved ? Icons.bookmark : Icons.bookmark_border_rounded,
                    ),
                    tap: save,
                    pad: 15,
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
