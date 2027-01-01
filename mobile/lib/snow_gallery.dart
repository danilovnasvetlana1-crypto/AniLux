part of 'work.dart';

class Gallery extends StatelessWidget {
  final List frames;
  const Gallery(this.frames, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 16),
      Row(
        children: [
          const Expanded(child: SparkTitle('Кадры из аниме')),
          Text('${frames.length}', style: caption),
        ],
      ),
      SizedBox(
        height: 116,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          cacheExtent: 212,
          itemExtent: 212,
          itemCount: frames.length,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => GalleryView(frames, i)),
                ),
                child: shot(frames[i]['x332Url'] ?? frames[i]['originalUrl']),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class GalleryView extends StatefulWidget {
  final List frames;
  final int start;
  const GalleryView(this.frames, this.start, {super.key});
  @override
  State<GalleryView> createState() => _GalleryView();
}

class _GalleryView extends State<GalleryView> {
  late int index = widget.start;
  late final controller = PageController(initialPage: index);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      title: Text('${index + 1} / ${widget.frames.length}'),
    ),
    body: PageView.builder(
      controller: controller,
      itemCount: widget.frames.length,
      onPageChanged: (i) => setState(() => index = i),
      itemBuilder: (_, i) => InteractiveViewer(
        maxScale: 4,
        child: shot(
          widget.frames[i]['originalUrl'] ?? widget.frames[i]['x332Url'],
          width: saveTraffic.value ? 800 :
              (MediaQuery.sizeOf(context).longestSide *
                  MediaQuery.devicePixelRatioOf(context)).round().clamp(800, 1600).toInt(),
          fit: BoxFit.contain,
        ),
      ),
    ),
  );
}

class Audience extends StatelessWidget {
  final Map status;
  final List scores;
  const Audience(this.status, this.scores, {super.key});
  @override
  Widget build(BuildContext context) {
    const names = {
      'completed': 'Просмотрено',
      'watching': 'Смотрят',
      'planned': 'Запланировано',
      'on_hold': 'Отложено',
      'dropped': 'Брошено',
    };
    final bins = {
      for (final r in scores) r['score'].toString(): r['count'] as int,
    };
    final peak = bins.values.fold<int>(1, (a, b) => a > b ? a : b);
    final total = names.keys.map((key) => status[key])
        .whereType<int>().fold<int>(0, (a, b) => a + b);
    final votes = bins.values.fold<int>(0, (a, b) => a + b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SparkTitle('В списках у зрителей'),
        Row(
          children: [
            const Expanded(child: Text('Внешняя статистика', style: caption)),
            IconButton(
              tooltip: 'Источник данных',
              icon: const Icon(Icons.info_outline, size: 19),
              onPressed: () => showDialog(
                context: context,
                builder: (c) => SimpleDialog(
                  title: const Text('Источник данных'),
                  children: [
                    SimpleDialogOption(
                      onPressed: () => launchUrl(Uri.parse(shiki)),
                      child: const Text('Shikimori · shikimori.io ↗'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        for (final e in names.entries)
          if (status[e.key] is int)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: [
                  SizedBox(width: 124, child: Text(e.value, style: caption)),
                  Expanded(
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(6),
                      value: total == 0 ? 0 : status[e.key] / total,
                      color: ice,
                      backgroundColor: Colors.white10,
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    child: Text(
                      compactNumber(status[e.key]),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            ),
        if (votes > 0) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xffffd166)),
              Text(
                ' Оценки · ${compactNumber(votes)}',
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (int i = 1; i <= 10; i++)
                Expanded(
                  child: Tooltip(
                    triggerMode: TooltipTriggerMode.tap,
                    message: '$i ★ · ${bins["$i"] ?? 0} оценок · '
                        '${(100 * (bins["$i"] ?? 0) / votes).toStringAsFixed(1)}%',
                    child: Column(
                      children: [
                        Container(
                          height: 84 * (bins['$i'] ?? 0) / peak,
                          margin: const EdgeInsets.fromLTRB(4, 14, 4, 5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(7),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [i == 10 ? gold : ice, const Color(0xff315bff)],
                            ),
                          ),
                        ),
                        Text('$i', style: caption),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
