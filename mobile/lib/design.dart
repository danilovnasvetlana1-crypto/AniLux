import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'catalog.dart';

const purple = Color(0xff7c4dff),
    lilac = Color(0xffbc9dff),
    bg = Color(0xff0d0d13),
    panel = Color(0xff1a1924),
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
    border: OutlineInputBorder(
      borderSide: BorderSide.none,
      borderRadius: BorderRadius.circular(16),
    ),
  ),
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: Color(0xff14131d),
    selectedItemColor: lilac,
    unselectedItemColor: muted,
    type: BottomNavigationBarType.fixed,
    selectedFontSize: 11,
    unselectedFontSize: 11,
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
  Widget build(BuildContext context) {
    final meta = item['meta'].toString().split('  ·  ');
    return InkWell(
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  cover(item),
                  if (meta.last.startsWith('★'))
                    Positioned(
                      top: 7,
                      left: 7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          meta.last,
                          style: caption.copyWith(
                            color: const Color(0xffffd36b),
                          ),
                        ),
                      ),
                    ),
                  if (saved)
                    const Positioned(
                      right: 5,
                      top: 4,
                      child: Icon(
                        Icons.bookmark_rounded,
                        color: lilac,
                        shadows: [Shadow(blurRadius: 6)],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            height: 37,
            child: Text(
              item['title'],
              style: const TextStyle(fontWeight: FontWeight.w700, height: 1.22),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            meta.first.isEmpty
                ? item['source']
                : meta.where((e) => !e.startsWith('★')).join(' · '),
            style: caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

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
