part of 'design.dart';

abstract final class Aurora {
  static const sky = Color(0xff070b14),
      deep = Color(0xff0d1728),
      surface = Color(0xff111d30),
      light = Color(0xff83d5ff),
      blue = Color(0xff439fff),
      royal = Color(0xff304fea),
      ink = Color(0xfff5f8ff),
      secondary = Color(0xff9aaac0);
  static const inset = 18.0;
  static const title = TextStyle(
    fontFamily: 'Manrope',
    fontSize: 32,
    height: 1.12,
    letterSpacing: -.7,
    fontWeight: FontWeight.w800,
    color: ink,
    shadows: [Shadow(blurRadius: 14, color: Colors.black)],
  );
  static const button = TextStyle(
    fontFamily: 'Manrope',
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );
  static const mist = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xe0070b14),
      Color(0x19070b14),
      Color(0x21070b14),
      Color(0xd6070b14),
      sky,
    ],
    stops: [0, .2, .38, .73, 1],
  );
  static const aurora = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff123553), Color(0xff0c2137), sky],
  );
}

class AuroraSlide extends StatelessWidget {
  final PageController controller;
  final int index;
  final Widget child;
  const AuroraSlide(this.controller, this.index, this.child, {super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: child,
    builder: (_, card) {
      final d = MediaQuery.disableAnimationsOf(context)
          ? 0.0
          : (positionOf(controller) - index).clamp(-1.0, 1.0);
      return Opacity(opacity: 1 - d.abs() * .52, child: _Parallax(d, card!));
    },
  );
}

class _Parallax extends InheritedWidget {
  final double shift;
  const _Parallax(this.shift, Widget child) : super(child: child);
  @override
  bool updateShouldNotify(_Parallax old) => shift != old.shift;
}

double positionOf(PageController c) =>
    c.hasClients && c.positions.length == 1 && c.position.hasContentDimensions
    ? c.page ?? 0
    : 0;

class LuxOrbit extends StatelessWidget {
  final PageController controller;
  final int count;
  const LuxOrbit(this.controller, this.count, {super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (_, child) {
      final pos = positionOf(controller).clamp(0.0, count - 1.0);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Aurora.inset),
        child: Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (_, box) {
                  final step = box.maxWidth / count;
                  return SizedBox(
                    height: 48,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Row(
                          children: [
                            for (int i = 0; i < count; i++)
                              Expanded(
                                child: Semantics(
                                  label: 'Рекомендация ${i + 1}',
                                  selected: i == pos.round(),
                                  button: true,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      if (!controller.hasClients) return;
                                      if (MediaQuery.disableAnimationsOf(
                                        context,
                                      ))
                                        controller.jumpToPage(i);
                                      else
                                        controller.animateToPage(
                                          i,
                                          duration: const Duration(
                                            milliseconds: 380,
                                          ),
                                          curve: Curves.easeOutCubic,
                                        );
                                    },
                                    child: SizedBox(
                                      height: 48,
                                      child: Center(
                                        child: Transform.rotate(
                                          angle: .7854,
                                          child: Container(
                                            width: 7,
                                            height: 7,
                                            color: ice.withAlpha(
                                              (100 *
                                                      (pos - i).abs().clamp(
                                                        0,
                                                        1,
                                                      ))
                                                  .round(),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Positioned(
                          left: (pos + .5) * step - 13,
                          child: const IgnorePointer(
                            child: CustomPaint(
                              size: Size.square(26),
                              painter: _Crystal(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 14),
            Text(
              '${(pos.round() + 1).toString().padLeft(2, "0")} / ${count.toString().padLeft(2, "0")}',
              style: caption,
            ),
          ],
        ),
      );
    },
  );
}

class AuroraLoading extends StatelessWidget {
  final double height;
  const AuroraLoading(this.height, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: const BoxDecoration(gradient: Aurora.aurora),
    padding: const EdgeInsets.all(22),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final w in [.65, .46, .85])
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: FractionallySizedBox(
              widthFactor: w,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: LinearProgressIndicator(
                  minHeight: 14,
                  value: MediaQuery.disableAnimationsOf(context) ? 0 : null,
                  color: Colors.white12,
                  backgroundColor: Colors.white10,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Crystal extends CustomPainter {
  const _Crystal();
  @override
  bool shouldRepaint(_Crystal old) => false;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.drawCircle(
      center,
      12,
      Paint()
        ..shader = const RadialGradient(
          colors: [Aurora.blue, Color(0x00439fff)],
        ).createShader(Offset.zero & size),
    );
    final path = Path()
      ..moveTo(13, 1)
      ..quadraticBezierTo(14, 12, 25, 13)
      ..quadraticBezierTo(14, 14, 13, 25)
      ..quadraticBezierTo(12, 14, 1, 13)
      ..quadraticBezierTo(12, 12, 13, 1)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xffccf6ff));
  }
}
