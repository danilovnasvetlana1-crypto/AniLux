import 'dart:math';
import 'package:flutter/material.dart';

class LuxPet extends StatefulWidget {
  final bool walking, alternate;
  final double size;
  const LuxPet({
    this.walking = false,
    this.alternate = false,
    this.size = 158,
    super.key,
  });
  @override
  State<LuxPet> createState() => _LuxPet();
}

class _LuxPet extends State<LuxPet> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.alternate ? 6400 : 3200),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.of(context) || MediaQuery.disableAnimationsOf(context)) {
      clock.stop();
    } else if (!clock.isAnimating) {
      clock.repeat();
    }
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Semantics(
    label: widget.alternate
        ? 'Люкс'
        : widget.walking
        ? 'Загрузка. Люкс шагает'
        : 'Люкс чешет живот',
    child: RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: PetPainter(
            clock,
            widget.walking,
            alternate: widget.alternate,
          ),
        ),
      ),
    ),
  );
}

class PetPainter extends CustomPainter {
  final Animation<double> phase;
  final bool walking, alternate;
  PetPainter(this.phase, this.walking, {this.alternate = false})
    : super(repaint: phase);
  @override
  bool shouldRepaint(PetPainter old) =>
      old.walking != walking ||
      old.alternate != alternate ||
      old.phase != phase;
  @override
  void paint(Canvas c, Size size) {
    final walk = alternate ? phase.value >= .5 : walking;
    final t = (alternate ? (phase.value * 2) % 1 : phase.value) * 2 * pi,
        stride = sin(4 * t),
        swing = walk ? stride : 0.0;
    final scale = size.shortestSide / 220;
    c.scale(scale, scale);
    if (alternate && walk) {
      final progress = (phase.value - .5) * 2;
      final shift = 30 * sin(progress * 2 * pi);
      c.translate(shift, 0);
      if (progress > .25 && progress < .75) {
        c.translate(220, 0);
        c.scale(-1, 1);
      }
    }
    const ink = Color(0xff142035),
        fur = Color(0xfffafdff),
        ice = Color(0xffc9ecff),
        pink = Color(0xffffb0c6);
    final brush = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void fill(Path path, Color color) {
      brush
        ..color = color
        ..style = PaintingStyle.fill;
      c.drawPath(path, brush);
    }

    void trace(Path path, [double width = 4, Color color = ink]) {
      brush
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width;
      c.drawPath(path, brush);
    }

    void shape(Path path, [Color color = fur]) {
      fill(path, color);
      trace(path);
    }

    Path oval(double x, double y, double rx, double ry) => Path()
      ..addOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
      );
    void line(
      double x,
      double y,
      double a,
      double b, [
      double w = 4,
      Color color = ink,
    ]) => trace(
      Path()
        ..moveTo(x, y)
        ..lineTo(a, b),
      w,
      color,
    );
    fill(oval(105, 202, 52 - 4 * swing.abs(), 6), const Color(0x60487af0));
    if (walk)
      for (int i = 0; i < 3; i++) {
        final f = (phase.value * 4 + i / 3) % 1;
        line(
          70 - 46 * f,
          193 + i * 4,
          76 - 46 * f,
          193 + i * 4,
          3,
          Color.fromRGBO(121, 190, 255, 1 - f),
        );
      }
    c.save();
    c.translate(walk ? 3 * sin(t) : 0, walk ? -5 * stride.abs() : 2 * sin(t));
    if (walk) {
      c.translate(220, 0);
      c.scale(-1, 1);
    }
    // The plume swings around the base, independently of the torso.
    c.save();
    c.translate(137, 155);
    c.rotate(.09 * sin(2 * t + .5));
    c.translate(-137, -155);
    shape(
      Path()
        ..moveTo(127, 152)
        ..cubicTo(154, 133, 161, 127, 157, 109)
        ..quadraticBezierTo(151, 89, 169, 77)
        ..lineTo(169, 85)
        ..quadraticBezierTo(184, 63, 202, 72)
        ..lineTo(195, 80)
        ..quadraticBezierTo(224, 89, 211, 124)
        ..lineTo(206, 118)
        ..quadraticBezierTo(213, 157, 178, 164)
        ..lineTo(180, 157)
        ..quadraticBezierTo(158, 180, 128, 167)
        ..close(),
      ice,
    );
    trace(
      Path()
        ..moveTo(168, 102)
        ..quadraticBezierTo(175, 85, 193, 89),
      5,
      fur,
    );
    trace(
      Path()
        ..moveTo(175, 140)
        ..quadraticBezierTo(187, 134, 184, 121),
      3,
      const Color(0xff79bee9),
    );
    c.restore();
    for (final side in [-1, 1]) {
      final x = 100 + side * 24 + side * 12 * swing;
      final lift = walk ? max(0.0, side * cos(4 * t) * 10) : 0.0;
      shape(oval(x, 188 - lift, 10, 12));
    }
    shape(
      Path()
        ..moveTo(57, 129)
        ..cubicTo(49, 172, 64, 191, 101, 191)
        ..cubicTo(150, 191, 154, 161, 142, 128)
        ..close(),
    );
    fill(oval(101, 164, 29, 21), const Color(0xffe9f8ff));
    c.save();
    c.translate(94, 110);
    c.rotate(.035 * sin(2 * t));
    c.translate(-94, -110);
    shape(
      Path()
        ..moveTo(40, 65)
        ..cubicTo(18, 44, 47, 16, 67, 25)
        ..quadraticBezierTo(77, 29, 78, 49)
        ..quadraticBezierTo(99, 42, 118, 53)
        ..cubicTo(132, 20, 171, 29, 164, 58)
        ..quadraticBezierTo(162, 69, 151, 71)
        ..quadraticBezierTo(172, 99, 155, 121)
        ..lineTo(160, 127)
        ..quadraticBezierTo(139, 144, 100, 144)
        ..quadraticBezierTo(52, 146, 28, 128)
        ..lineTo(33, 123)
        ..quadraticBezierTo(14, 98, 40, 65)
        ..close(),
    );
    for (final side in [-1, 1]) {
      c.save();
      c.translate(side < 0 ? 56 : 141, 48);
      c.rotate(side * .42);
      fill(oval(0, 0, 12, 14), ice);
      trace(
        Path()
          ..moveTo(-7, 6)
          ..quadraticBezierTo(1, -2, 8, 5)
          ..moveTo(0, 1)
          ..lineTo(1, -9),
        3,
      );
      c.restore();
      final x = 92.0 + side * 27;
      fill(oval(92 + side * 43, 111, 17, 9), pink);
      for (int i = 0; i < 3; i++) {
        final a = 92.0 + side * 43 - 7 + i * 6;
        line(a, 113, a + 3, 108, 2, const Color(0xffbc627e));
      }
      c.save();
      c.translate(x, 98);
      c.scale(1, 1 - .94 * pow(max(0.0, cos(t - .6)), 110));
      fill(oval(0, 0, 12, 9), ink);
      fill(oval(1, -4, 6, 3.4), fur);
      line(-6, 4, 6, 4, 1.8, ice);
      c.restore();
      line(x - 12, 105, x + 12, 105, 3.4);
      line(x - side * 10, 85, x - side * 14, 81, 3.5);
      for (int i = -1; i < 2; i++) {
        line(
          92 + side * 64,
          111 + i * 8,
          92 + side * (78 - i.abs() * 3),
          111 + i * 15,
          3.4,
        );
      }
    }
    fill(oval(92, 91, 11, 10), const Color(0xffe2f4ff));
    shape(
      Path()
        ..moveTo(88, 118)
        ..quadraticBezierTo(94, 138, 99, 118)
        ..close(),
      pink,
    );
    trace(
      Path()
        ..moveTo(83, 114)
        ..quadraticBezierTo(87, 121, 93, 115)
        ..quadraticBezierTo(98, 121, 103, 115),
      3.6,
    );
    c.restore();
    // Front paws pivot at the shoulders. The near paw rubs the belly in short bursts.
    final scratch = walk ? 0.0 : sin(10 * t) * max(0.0, sin(t) + .28);
    for (final side in [-1, 1]) {
      c.save();
      c.translate(100 + side * 38, walk ? 143 : 148);
      c.rotate(
        walk
            ? side * stride * .78
            : side < 0
            ? -.22
            : .22 + scratch * .18,
      );
      shape(
        Path()
          ..moveTo(-side * 3, 0)
          ..cubicTo(
            -side * 19,
            -3,
            -side * 34,
            14 + scratch * 5,
            -side * 21,
            19 + scratch * 5,
          )
          ..quadraticBezierTo(-side * 4, 23 + scratch * 4, 2, 12),
      );
      c.restore();
    }
    c.restore();
  }
}
