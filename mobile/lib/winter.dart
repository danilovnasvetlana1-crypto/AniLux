import 'dart:math';
import 'package:flutter/material.dart';

/// A gesture-neutral overlay. Dragging a list never starts a burst.
class SnowTaps extends StatefulWidget {
  final Widget child;
  const SnowTaps(this.child, {super.key});
  @override
  State<SnowTaps> createState() => _SnowTaps();
}

class _SnowTaps extends State<SnowTaps> {
  final starts = <int, Offset>{};
  final flakes = <int, Offset>{};
  int seed = 0;
  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (e) => starts[e.pointer] = e.localPosition,
    onPointerMove: (e) {
      final start = starts[e.pointer];
      if (start != null && (start - e.localPosition).distance > 10)
        starts.remove(e.pointer);
    },
    onPointerCancel: (e) => starts.remove(e.pointer),
    onPointerUp: (e) {
      if (starts.remove(e.pointer) == null ||
          MediaQuery.disableAnimationsOf(context))
        return;
      setState(() {
        if (flakes.length >= 6) flakes.remove(flakes.keys.first);
        flakes[++seed] = e.localPosition;
      });
    },
    child: Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        for (final entry in flakes.entries)
          Positioned(
            key: ValueKey(entry.key),
            left: entry.value.dx - 78,
            top: entry.value.dy - 78,
            width: 156,
            height: 186,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 710),
                  onEnd: () {
                    if (mounted) setState(() => flakes.remove(entry.key));
                  },
                  builder: (_, t, child) =>
                      CustomPaint(painter: SnowPainter(t, entry.key)),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class SnowPainter extends CustomPainter {
  final double t;
  final int seed;
  SnowPainter(this.t, this.seed);
  @override
  bool shouldRepaint(SnowPainter old) => old.t != t || old.seed != seed;
  @override
  void paint(Canvas c, Size size) {
    final r = Random(seed);
    final brush = Paint()..strokeCap = StrokeCap.round;
    for (int i = 0; i < 13; i++) {
      final angle = i * 2 * pi / 13 + r.nextDouble() * .25;
      final distance = (24 + 40 * r.nextDouble()) * (1 - pow(1 - t, 3));
      final radius = (2 + 3 * r.nextDouble()) * (1 - t * .5);
      brush
        ..color = (i.isEven ? Colors.white : const Color(0xff9addff)).withAlpha(
          ((1 - t * t) * 250).round(),
        )
        ..strokeWidth = 1.4;
      c.save();
      c.translate(
        78 + distance * cos(angle),
        78 + distance * sin(angle) + 44 * t * t,
      );
      c.rotate(t * 4 + angle);
      if (i % 3 == 0) {
        c.drawCircle(Offset.zero, radius * .57, brush);
      } else {
        for (int j = 0; j < 6; j++) {
          c.rotate(pi / 3);
          c.drawLine(Offset.zero, Offset(radius, 0), brush);
          if (radius > 3) {
            c.drawLine(
              Offset(radius * .55, 0),
              Offset(radius * .85, -1.1),
              brush,
            );
            c.drawLine(
              Offset(radius * .55, 0),
              Offset(radius * .85, 1.1),
              brush,
            );
          }
        }
      }
      c.restore();
    }
  }
}
