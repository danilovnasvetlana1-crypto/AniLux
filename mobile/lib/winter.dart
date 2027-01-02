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
          !snowEnabled.value ||
          !frostMotion.value ||
          MediaQuery.disableAnimationsOf(context))
        return;
      setState(() {
        if (flakes.length >= 1) flakes.remove(flakes.keys.first);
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
            left: entry.value.dx - 52,
            top: entry.value.dy - 52,
            width: 104,
            height: 104,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 300),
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
    for (int i = 0; i < 6; i++) {
      final angle = i * 2 * pi / 6 + r.nextDouble() * .25;
      final distance = (12 + 22 * r.nextDouble()) * (1 - pow(1 - t, 3));
      final radius = (2 + 3 * r.nextDouble()) * (1 - t * .5);
      brush
        ..color = const Color(0xff9addff).withAlpha(((1 - t * t) * 220).round())
        ..strokeWidth = 1.4;
      c.save();
      c.translate(
        52 + distance * cos(angle),
        52 + distance * sin(angle) + 12 * t * t,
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
final snowEnabled = ValueNotifier(true);
final frostMotion = ValueNotifier(true);

class WinterSky extends StatefulWidget {
  final Widget child;
  final bool snowOnly, profile;
  const WinterSky(
    this.child, {
    super.key,
    this.snowOnly = false,
    this.profile = false,
  });
  @override
  State<WinterSky> createState() => _WinterSky();
}

class _WinterSky extends State<WinterSky> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 48),
  );

  @override
  void initState() {
    super.initState();
    homeBusy.addListener(sync);
    snowEnabled.addListener(sync);
    frostMotion.addListener(sync);
    reducedEffects.addListener(sync);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sync();
  }

  bool scrolling = false;
  void sync() {
    if (!scrolling &&
        TickerMode.of(context) &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        activePlayers == 0 &&
        !homeBusy.value &&
        !reducedEffects.value &&
        snowEnabled.value &&
        frostMotion.value &&
        !MediaQuery.disableAnimationsOf(context)) {
      if (!clock.isAnimating) clock.repeat();
    } else {
      clock.stop();
    }
  }

  @override
  void dispose() {
    homeBusy.removeListener(sync);
    snowEnabled.removeListener(sync);
    frostMotion.removeListener(sync);
    reducedEffects.removeListener(sync);
    clock.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (!widget.snowOnly)
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: Theme.of(context).brightness == Brightness.light
                  ? const [Color(0xfff7fcff), Color(0xffd8edff), Colors.white]
                  : const [
                      Color(0xff060a15),
                      Color(0xff0c1933),
                      Color(0xff070b16),
                    ],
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
      if (!MediaQuery.disableAnimationsOf(context))
        RepaintBoundary(
          child: IgnorePointer(
            child: CustomPaint(
              painter: SkyPainter(
                clock,
                profile: widget.profile,

                light: Theme.of(context).brightness == Brightness.light,
              ),
            ),
          ),
        ),
      if (widget.snowOnly)
        NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.depth == 0 &&
                (n is ScrollStartNotification || n is ScrollEndNotification)) {
              scrolling = n is ScrollStartNotification;
              sync();
            }
            return false;
          },
          child: widget.child,
        )
      else
        widget.child,
    ],
  );
}

class SkyPainter extends CustomPainter {
  final Animation<double> clock;

  final bool light, profile;
  SkyPainter(this.clock, {this.light = false, this.profile = false})
    : super(repaint: Listenable.merge([clock, frostMotion, snowEnabled]));
  @override
  bool shouldRepaint(SkyPainter old) =>
      clock != old.clock || light != old.light || profile != old.profile;
  @override
  void paint(Canvas c, Size size) {
    if (!snowEnabled.value ||
        !frostMotion.value ||
        reducedEffects.value ||
        activePlayers > 0)
      return;

    final p = Paint()..strokeCap = StrokeCap.round;
    for (int i = 0; i < 10; i++) {
      final a = clock.value * 2 * pi;
      final r = profile ? (i.isEven ? 3.4 : 6.4) : 2.0 + (i * 13 % 11) * .52;
      final x = ((i * .618034 + .09) % 1) * size.width + 11 * sin(a * 4 + i);
      final y =
          (((i * .381966) % 1 + clock.value * (i % 3 + 1)) *
                  (size.height + 18)) %
              (size.height + 18) -
          9;
      p
        ..color = (light
            ? Color.fromARGB(44 + i * 11 % 45, 14, 108, 205)
            : Color.fromARGB(27 + i * 11 % 32, 128, 207, 255))
        ..strokeWidth = r > 5 ? 1.2 : .85;
      c.save();
      c.translate(x, y);
      if (profile) {
        p.color = light ? const Color(0x883586d5) : const Color(0x888edbff);
        c.drawCircle(
          Offset.zero,
          r * 2,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0x4465ccff), Color(0x0065ccff)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 2)),
        );
      }
      c.rotate(a + i);
      c.drawCircle(
        Offset.zero,
        r * 1.15,
        Paint()..color = const Color(0x1059baff),
      );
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

class ForegroundMotion extends StatefulWidget {
  final Widget child;
  const ForegroundMotion({super.key, required this.child});
  @override
  State<ForegroundMotion> createState() => _ForegroundMotion();
}

class _ForegroundMotion extends State<ForegroundMotion> {
  bool active = true;
  late final AppLifecycleListener listener;
  @override
  void initState() {
    super.initState();
    active =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    listener = AppLifecycleListener(
      onStateChange: (s) {
        final next = s == AppLifecycleState.resumed;
        if (next != active && mounted) setState(() => active = next);
      },
    );
  }

  @override
  void dispose() {
    listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      TickerMode(enabled: active, child: widget.child);
}

final homeBusy = ValueNotifier(false);
