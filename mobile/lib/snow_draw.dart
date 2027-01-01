import 'dart:math';
import 'package:flutter/material.dart';
import 'catalog.dart';
import 'design.dart';

String identityOf(Json row) =>
    sid(row) == null ? row['key'].toString() : 'shiki:${sid(row)}';

Json? drawNext(List<Json> rows, String? last, Random rng) {
  final available = rows.where((e) => identityOf(e) != last).toList();
  return available.isEmpty ? null : available[rng.nextInt(available.length)];
}

class SnowDraw extends StatefulWidget {
  final List<Json> pool;
  final Json first;
  final ValueChanged<Json> onDraw;
  const SnowDraw(this.pool, this.first, this.onDraw, {super.key});
  @override
  State<SnowDraw> createState() => _SnowDraw();
}

class _SnowDraw extends State<SnowDraw> {
  late Json item = widget.first;
  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context);
    final again = widget.pool.any((v) => identityOf(v) != identityOf(item));
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 356),
              child: TweenAnimationBuilder<double>(
                key: ValueKey(identityOf(item)),
                duration: disabled ? Duration.zero : const Duration(seconds: 1),
                tween: Tween(begin: disabled ? 1.0 : 0.0, end: 1.0),
                builder: (_, t, body) {
                  final v = Curves.easeOutQuart.transform(t);
                  return CustomPaint(
                    foregroundPainter: _Swirl(t),
                    child: Transform.scale(
                      scale: .74 + .26 * v,
                      child: Opacity(opacity: v, child: body),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xff214d73),
                        Color(0xff0c1d38),
                        Color(0xff13294b),
                      ],
                    ),
                    border: Border.all(color: ice.withValues(alpha: .55)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x663886ce), blurRadius: 32),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.ac_unit_rounded,
                            color: ice,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Случайное аниме',
                              style: caption.copyWith(
                                color: ice,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Закрыть',
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      SizedBox(
                        height: (MediaQuery.sizeOf(context).height * .35)
                            .clamp(148.0, 310.0)
                            .toDouble(),
                        child: AspectRatio(
                          aspectRatio: .69,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(19),
                            child: cover(item),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        titleOnly(item),
                        style: heading,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.center,
                        children: [
                          if ((item['year'] ?? '') != '')
                            Text('${item["year"]}', style: caption),
                          if ((item['score'] ?? 0) > 0)
                            FrostRating(item['score']),
                          if (episodeLabel(item) case final String label)
                            Text(label, style: caption),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () => Navigator.pop(context, item),
                              child: const Text('Открыть'),
                            ),
                          ),
                          if (again) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextButton(
                                onPressed: () {
                                  final next = drawNext(
                                    widget.pool,
                                    identityOf(item),
                                    Random(),
                                  );
                                  if (next == null) return;
                                  widget.onDraw(next);
                                  setState(() => item = next);
                                },
                                child: const Text('Ещё раз'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Swirl extends CustomPainter {
  final double t;
  _Swirl(this.t);
  @override
  bool shouldRepaint(_Swirl old) => old.t != t;
  @override
  void paint(Canvas c, Size size) {
    if (t >= 1) return;
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.5;
    final center = size.center(Offset.zero);
    for (int i = 0; i < 32; i++) {
      final a = i * 2.4 + t * pi * 2 * (1 + i % 3 * .16);
      final r = (.12 + .41 * t) * (1 - (i % 5) * .054);
      p.color = (i.isEven ? ice : Colors.white).withValues(
        alpha: sin(t * pi) * .95,
      );
      final point =
          center + Offset(cos(a) * size.width, sin(a) * size.height) * r;
      for (int k = 0; k < 3; k++) {
        final v = Offset.fromDirection(a + k * pi / 3, 2.0 + i % 4);
        c.drawLine(point - v, point + v, p);
      }
    }
  }
}
