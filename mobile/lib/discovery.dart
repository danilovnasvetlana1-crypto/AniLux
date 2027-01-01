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
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: tap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 230),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: active
                  ? const [Color(0xff184b9d), Color(0xff081531)]
                  : const [Color(0xff1b2037), Color(0xff101425)],
            ),
            border: Border.all(
              color: active ? const Color(0xff56aaff) : Colors.white12,
            ),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0xaa1567ed),
                      blurRadius: 14,
                      spreadRadius: 1,
                    ),
                    BoxShadow(
                      color: Colors.black87,
                      blurRadius: 6,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: active ? skyBlue : muted),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: active ? Colors.white : const Color(0xffc5ccdf),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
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
        padding: const EdgeInsets.fromLTRB(15, 4, 15, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, item) in books.indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              SizedBox(width: w, height: h + 65, child: item),
            ],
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
