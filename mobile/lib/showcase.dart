import 'package:flutter/material.dart';
import 'catalog.dart';
import 'design.dart';
import 'title_page.dart' show russian;

class CatalogCover extends StatelessWidget {
  final Json item;
  final bool saved, dense;
  final VoidCallback open, save;
  const CatalogCover(
    this.item, {
    required this.saved,
    required this.dense,
    required this.open,
    required this.save,
    super.key,
  });

  void preview(BuildContext context) {
    final text = russian(item['info']);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(width: 92, height: 132, child: cover(item)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titleOnly(item), style: heading),
                        const SizedBox(height: 8),
                        Text(facts, style: secondaryLabel),
                        Text(
                          genresLabel(item),
                          style: secondaryLabel.copyWith(color: accentInk),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (text != null && text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    text,
                    style: const TextStyle(height: 1.55),
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pop(c);
                  open();
                },
                child: const Text('Открыть аниме'),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(c);
                  save();
                },
                icon: Icon(
                  saved
                      ? Icons.bookmark_remove_outlined
                      : Icons.bookmark_add_outlined,
                ),
                label: Text(saved ? 'Убрать из списка' : 'В мой список'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get facts => [
    item['year'],
    item['format'],
    if (!dense && item['episodeCount'] != null) '${item["episodeCount"]} сер.',
  ].whereType<String>().where((s) => s.isNotEmpty).join('  ·  ');
  @override
  Widget build(BuildContext context) {
    final age = ageBand(item['age'] ?? item['rating']);
    final active = item['ongoing'] == true || item['statusLabel'] == 'Онгоинг';
    return Semantics(
      button: true,
      onLongPressHint: 'Быстрый просмотр',
      child: PosterPress(
        InkWell(
          onTap: open,
          onLongPress: () => preview(context),
          borderRadius: BorderRadius.circular(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(dense ? 14 : 20),
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 10,
                        offset: Offset(0, 4),
                        color: Colors.black45,
                      ),
                    ],
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(dense ? 14 : 20),
                    border: Border.all(color: const Color(0x776ebcea)),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      posterFlight(
                        context,
                        tag: 'catalog-${item["key"]}',
                        child: cover(item),
                      ),
                      if ((item['score'] ?? 0) > 0)
                        Positioned(
                          top: 7,
                          right: 5,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: gold,
                                  size: 13,
                                ),
                                Text(
                                  (item['score'] as num).toStringAsFixed(1),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x66030d21),
                              Colors.transparent,
                              Color(0xbb030d21),
                            ],
                            stops: [0, .46, 1],
                          ),
                        ),
                      ),
                      if (age != null)
                        Positioned(
                          top: 7,
                          left: 5,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              child: Text(
                                age,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (active)
                        Positioned(
                          bottom: 15,
                          left: 10,
                          child: Text(
                            dense ? '●' : '●  Онгоинг',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xff99f1db),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: IconButton(
                          tooltip: saved ? 'Убрать из списка' : 'В мой список',
                          onPressed: save,
                          icon: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: saved ? ice : Colors.black54,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              saved
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_add_outlined,
                              color: saved ? Colors.black : Colors.white,
                              size: 19,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(dense ? 33 : 38),
                child: Text(
                  titleOnly(item),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: dense ? 13 : 15,
                    height: 1.23,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                facts,
                textAlign: TextAlign.center,
                style: secondaryLabel.copyWith(fontSize: dense ? 11 : 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (!dense)
                Text(
                  genresLabel(item),
                  textAlign: TextAlign.center,
                  style: secondaryLabel.copyWith(
                    fontSize: 12,
                    color: accentInk,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
