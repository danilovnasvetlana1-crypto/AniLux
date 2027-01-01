import 'ice_ui.dart';
import 'package:flutter/material.dart';

import 'design.dart';

const skyBlue = Color(0xff93cbff), night = Color(0xff090f22);

class Glow extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback tap;
  const Glow(this.label, this.icon, this.active, this.tap, {super.key});
  @override
  Widget build(BuildContext c) => Semantics(
    button: true,
    selected: active,
    child: Padding(
      padding: const EdgeInsets.only(right: 10),
      child: IcePress(
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: snowDay.value
                      ? dayAccent
                      : active
                      ? skyBlue
                      : muted,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: snowDay.value
                        ? dayInk
                        : active
                        ? Colors.white
                        : const Color(0xffc5ccdf),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        active: active,
      ),
    ),
  );
}

class BlueShelf extends StatelessWidget {
  final int columns;
  final List<Widget> books;
  const BlueShelf(this.columns, this.books, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, c) {
      final w = (c.maxWidth - 30 - (columns - 1) * 10) / columns;
      final h = w * 1.5;
      return Padding(
        padding: const EdgeInsets.fromLTRB(15, 4, 15, 2),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, item) in books.indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  SizedBox(
                    width: w,
                    height: h + 25 + MediaQuery.textScalerOf(context).scale(42),
                    child: item,
                  ),
                ],
              ],
            ),
            const SnowShelf(),
          ],
        ),
      );
    },
  );
}

Future<String?> pickGenre(BuildContext context, List<String> genres) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (ctx, refresh) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * .58,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Найти жанр',
                      ),
                      onChanged: (v) =>
                          refresh(() => query = v.trim().toLowerCase()),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        ListTile(
                          title: const Text('Все жанры'),
                          leading: const Icon(Icons.clear_all),
                          onTap: () => Navigator.pop(ctx, ''),
                        ),
                        for (final name in genres)
                          if (name.toLowerCase().contains(query))
                            ListTile(
                              title: Text(name),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.pop(ctx, name),
                            ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
