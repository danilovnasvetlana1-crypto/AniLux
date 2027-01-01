import 'package:flutter/material.dart';

class IcePress extends StatefulWidget {
  final Widget child;
  final bool active;
  const IcePress(this.child, {this.active = false, super.key});
  @override
  State<IcePress> createState() => _IcePress();
}

class _IcePress extends State<IcePress> {
  bool down = false;
  void press(bool v) {
    if (down != v) setState(() => down = v);
  }

  @override
  Widget build(BuildContext context) {
    final lit = widget.active || down;
    return Listener(
      onPointerDown: (_) => press(true),
      onPointerUp: (_) => press(false),
      onPointerCancel: (_) => press(false),
      child: AnimatedScale(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 110),
        scale: down ? .955 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: lit
                  ? const [Color(0xff286198), Color(0xff142d59)]
                  : const [Color(0xb3315076), Color(0x9912223a)],
            ),
            border: Border.all(
              color: lit ? const Color(0xff94e7ff) : const Color(0x445faedf),
            ),
            boxShadow: lit
                ? const [BoxShadow(color: Color(0x553499ff), blurRadius: 12)]
                : null,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class SnowShelf extends StatelessWidget {
  const SnowShelf({super.key});
  @override
  Widget build(BuildContext context) => const RepaintBoundary(
    child: CustomPaint(size: Size(double.infinity, 23), painter: _Drift()),
  );
}

class _Drift extends CustomPainter {
  const _Drift();
  @override
  void paint(Canvas c, Size size) {
    final w = size.width;
    final rim = Path()..moveTo(0, 7);
    for (int i = 0; i < 8; i++) {
      final x = w * i / 8, dx = w / 8;
      rim.cubicTo(
        x + dx * .18,
        i.isEven ? 0 : 8,
        x + dx * .65,
        i % 3 == 0 ? 0 : 5,
        x + dx,
        6,
      );
    }
    rim.lineTo(w, 10);
    rim.lineTo(0, 10);
    rim.close();
    for (double x = 7; x < w - 10; x += 31) {
      final length = 5 + (x.toInt() % 11);
      rim.moveTo(x, 8);
      rim.lineTo(x + 3, 8 + length.toDouble());
      rim.lineTo(x + 6, 8);
      rim.close();
    }
    c.drawPath(
      rim,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffefffff), Color(0xff85cef6), Color(0x332d7cbc)],
          stops: [.14, .4, 1],
        ).createShader(Offset.zero & size),
    );
    c.drawLine(
      const Offset(0, 10),
      Offset(w, 10),
      Paint()
        ..color = const Color(0xff5286bd)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_Drift old) => false;
}

class IceLoading extends StatefulWidget {
  final Widget child;
  const IceLoading(this.child, {super.key});
  @override
  State<IceLoading> createState() => _IceLoading();
}

class _IceLoading extends State<IceLoading>
    with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1450),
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
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: clock,
      child: widget.child,
      builder: (_, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(clock.value * 4 - 3, -.2),
          end: Alignment(clock.value * 4 - 1, .2),
          colors: const [
            Color(0xff162840),
            Color(0xff335b80),
            Color(0xff162840),
          ],
        ).createShader(bounds),
        child: child,
      ),
    ),
  );
}
