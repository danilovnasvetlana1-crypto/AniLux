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
          !frostMotion.value ||
          activePlayers > 0 ||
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

int activePlayers = 0;
final frostMotion = ValueNotifier(true);

class WinterSky extends StatefulWidget {
  final Widget child;
  const WinterSky(this.child, {super.key});
  @override
  State<WinterSky> createState() => _WinterSky();
}

class _WinterSky extends State<WinterSky> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 120),
  );
  final offset = ValueNotifier(0.0);
  @override
  void initState() {
    super.initState();
    frostMotion.addListener(sync);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sync();
  }

  void sync() {
    if (frostMotion.value && !MediaQuery.disableAnimationsOf(context)) {
      if (!clock.isAnimating) clock.repeat();
    } else {
      clock.stop();
    }
  }

  @override
  void dispose() {
    frostMotion.removeListener(sync);
    clock.dispose();
    offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff060a15), Color(0xff0c1933), Color(0xff070b16)],
          ),
        ),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(.35, -.3),
            radius: .96,
            colors: [Color(0x3043caff), Color(0x002472dc)],
          ),
        ),
      ),
      RepaintBoundary(
        child: IgnorePointer(child: CustomPaint(painter: _Sky(clock, offset))),
      ),
      NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis == Axis.vertical && n.depth == 0)
            offset.value = n.metrics.pixels;
          return false;
        },
        child: widget.child,
      ),
    ],
  );
}

class _Sky extends CustomPainter {
  final Animation<double> clock;
  final ValueNotifier<double> offset;
  _Sky(this.clock, this.offset)
    : super(repaint: Listenable.merge([clock, offset, frostMotion]));
  @override
  bool shouldRepaint(_Sky old) => clock != old.clock;
  @override
  void paint(Canvas c, Size size) {
    if (!frostMotion.value || reducedEffects.value || activePlayers > 0) return;

    final rng = Random(83), p = Paint()..strokeCap = StrokeCap.round;
    for (int i = 0; i < 9; i++) {
      final a = clock.value * 2 * pi;
      final r = 1.5 + rng.nextDouble() * 6;
      final x = rng.nextDouble() * size.width + 6 * sin(a * 2 + i);
      final y =
          ((rng.nextDouble() + clock.value * (i % 3 == 0 ? 2 : 1)) *
                      (size.height + 18) -
                  offset.value * .055) %
              (size.height + 18) -
          9;
      p
        ..color = Color.fromARGB(18 + rng.nextInt(43), 132, 202, 255)
        ..strokeWidth = r > 5 ? 1.2 : .85;
      c.save();
      c.translate(x, y);
      c.rotate(a + i);
      if (r < 3)
        c.drawCircle(Offset.zero, r / 2, p);
      else
        for (int k = 0; k < 6; k++) {
          c.rotate(pi / 3);
          c.drawLine(Offset.zero, Offset(r, 0), p);
          for (final d in [-1, 1]) {
            c.drawLine(Offset(r * .52, 0), Offset(r * .78, d * r * .22), p);
          }
        }
      c.restore();
    }
  }
}

final reducedEffects = ValueNotifier(false);
void monitorFrames() {
  var total = 0, slow = 0;
  WidgetsBinding.instance.addTimingsCallback((batch) {
    if (reducedEffects.value || activePlayers > 0) return;
    for (final timing in batch) {
      total++;
      if (max(
            timing.buildDuration.inMilliseconds,
            timing.rasterDuration.inMilliseconds,
          ) >
          25)
        slow++;
      if (total >= 120) {
        if (slow >= 36) {
          reducedEffects.value = true;
          PaintingBinding.instance.imageCache.maximumSizeBytes = 40 << 20;
          return;
        }
        total = 0;
        slow = 0;
      }
    }
  });
}
