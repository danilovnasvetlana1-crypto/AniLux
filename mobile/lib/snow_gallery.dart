part of 'work.dart';

class Gallery extends StatelessWidget {
  final List frames;
  const Gallery(this.frames, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 24),
      Row(
        children: [
          const Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Кадры из аниме', style: heading),
            ),
          ),
          Text('${frames.length}', style: caption),
        ],
      ),
      SizedBox(
        height: 148,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          cacheExtent: 274,
          itemExtent: 274,
          itemCount: frames.length,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => GalleryView(frames, i)),
                ),
                child: shot(
                  frames[i]['x332Url'] ?? frames[i]['originalUrl'],
                  width: 528,
                ),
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
          width: saveTraffic.value
              ? 800
              : (MediaQuery.sizeOf(context).longestSide *
                        MediaQuery.devicePixelRatioOf(context))
                    .round()
                    .clamp(800, 1600)
                    .toInt(),
          fit: BoxFit.contain,
        ),
      ),
    ),
  );
}

class Audience extends StatelessWidget {
  final Map status;
  final List scores;
  final double? average;
  const Audience(this.status, this.scores, {super.key, this.average});
  static const labels = {
    'planned': 'Запланировано',
    'watching': 'Смотрят',
    'completed': 'Просмотрено',
    'on_hold': 'Отложено',
    'dropped': 'Брошено',
  };
  @override
  Widget build(BuildContext context) {
    final bins = {
      for (final e in scores)
        if (e['count'] is int) e['score'].toString(): e['count'] as int,
    };
    final votes = bins.values.fold<int>(0, (a, b) => a + b);
    final peak = bins.values.fold<int>(1, (a, b) => a > b ? a : b);
    final total = labels.keys
        .map((k) => status[k])
        .whereType<int>()
        .fold<int>(0, (a, b) => a + b);
    final mean =
        average ??
        (votes == 0
            ? 0
            : bins.entries.fold<int>(
                    0,
                    (a, b) => a + int.parse(b.key) * b.value,
                  ) /
                  votes);
    const palette = [Color(0xff809bc4), ice, Color(0xff77e3c1), gold, coral];
    Widget source() => TextButton(
      onPressed: () => launchUrl(Uri.parse(shiki)),
      child: const Text('Shikimori ↗', style: caption),
    );
    return TweenAnimationBuilder<double>(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 550),
      tween: Tween(begin: 0.0, end: 1.0),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status.isNotEmpty) ...[
            section('В списках у зрителей'),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Всего · $total', style: caption),
                source(),
              ],
            ),
            for (final (i, e) in labels.entries.indexed)
              if (status[e.key] is int)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          strokeCap: StrokeCap.round,
                          value: total == 0 ? 0 : t * status[e.key] / total,
                          color: palette[i],
                          backgroundColor: Colors.white10,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          e.value,
                          style: caption.copyWith(color: Colors.white),
                        ),
                      ),
                      Text('${status[e.key]}', style: caption),
                      const SizedBox(width: 10),
                      Text(
                        '${(total == 0 ? 0 : 100 * status[e.key] / total).toStringAsFixed(1)}%',
                        style: caption.copyWith(color: palette[i]),
                      ),
                    ],
                  ),
                ),
          ],
          if (votes > 0) ...[
            section('Оценки зрителей'),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                FrostRating(mean.toStringAsFixed(2)),
                Text('$votes голосов', style: caption),
                source(),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 1; i <= 10; i++)
                  Expanded(
                    child: Tooltip(
                      triggerMode: TooltipTriggerMode.tap,
                      message:
                          '$i ★ · ${bins["$i"] ?? 0} · ${(100 * (bins["$i"] ?? 0) / votes).toStringAsFixed(1)}%',
                      child: Column(
                        children: [
                          SizedBox(
                            height: 78,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 10,
                                height: 76 * t * (bins['$i'] ?? 0) / peak,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      bins['$i'] == peak ? gold : ice,
                                      const Color(0xff3566bf),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text('$i', style: caption),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
