import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'catalog.dart';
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
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [night, Color(0xff101d3a), Color(0xff163869), night],
            stops: [0, .4, .74, 1],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 3,
              right: 3,
              top: h + 12,
              child: Container(
                height: 11,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xff91d7ff),
                      Color(0xff3288ff),
                      Color(0xff173f9a),
                      Color(0xff081944),
                    ],
                    stops: [0, .23, .56, 1],
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x88307aff), blurRadius: 16),
                    BoxShadow(
                      color: Colors.black54,
                      offset: Offset(0, 7),
                      blurRadius: 5,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 12, 15, 8),
              child: Row(
                children: [
                  for (int i = 0; i < books.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    SizedBox(width: w, height: h + 78, child: books[i]),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class TrailerStrip extends StatelessWidget {
  final List<Json> rows;
  final int slide;
  const TrailerStrip(this.rows, this.slide, {super.key});
  @override
  Widget build(BuildContext context) {
    final trailers = rows.where((r) => r['trailer'] != null).toList();
    if (trailers.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Row(
            children: [
              Icon(Icons.smart_display_rounded, color: skyBlue, size: 19),
              SizedBox(width: 8),
              Text('Трейлеры', style: heading),
              Spacer(),
              Text('YouTube ↗', style: caption),
            ],
          ),
        ),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: trailers.length,
            separatorBuilder: (_, i) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final row = trailers[i], id = row['trailer'];
              final current =
                  slide < rows.length && row['key'] == rows[slide]['key'];
              return SizedBox(
                width: 146,
                child: InkWell(
                  onTap: () async {
                    try {
                      if (await launchUrl(
                        Uri.https('www.youtube.com', '/watch', {'v': id}),
                        mode: LaunchMode.externalApplication,
                      ))
                        return;
                    } catch (_) {}
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Не удалось открыть трейлер'),
                        ),
                      );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 84,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: current ? skyBlue : Colors.white12,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                'https://i.ytimg.com/vi/$id/hqdefault.jpg',
                                fit: BoxFit.cover,
                                errorBuilder: (_, e, t) => cover(row),
                              ),
                              const ColoredBox(color: Colors.black26),
                              const Center(
                                child: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Colors.black54,
                                  child: Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        row['title'],
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: current ? skyBlue : Colors.white,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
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
