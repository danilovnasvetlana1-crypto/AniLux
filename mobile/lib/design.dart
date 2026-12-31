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
  final VoidCallback? open;
  const Feature(this.item, {this.open, super.key});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: open,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(open == null ? 0 : 22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          cover(item),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black26, Colors.transparent, Color(0xf5090811)],
                stops: [0, .27, 1],
              ),
            ),
          ),
          Positioned(
            bottom: 18,
            left: 16,
            right: 16,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['source'].toString().toUpperCase(),
                        style: caption.copyWith(
                          color: lilac,
                          letterSpacing: 1.6,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item['title'],
                        style: heading.copyWith(fontSize: 21),
                        maxLines: open == null ? 4 : 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (item['meta'] != '')
                        Text(
                          item['meta'],
                          style: caption.copyWith(color: Colors.white),
                        ),
                    ],
                  ),
                ),
                if (open != null)
                  const CircleAvatar(
                    backgroundColor: purple,
                    foregroundColor: Colors.white,
                    child: Icon(Icons.arrow_forward_rounded),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
