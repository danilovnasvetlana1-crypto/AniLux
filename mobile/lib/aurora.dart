part of 'design.dart';

abstract final class Aurora {
  static const sky = Color(0xff070d1b),
      deep = Color(0xff0d192e),
      surface = Color(0xff12223b),
      light = Color(0xffa4e6ff),
      blue = Color(0xff65ccff),
      royal = Color(0xff315bff),
      ink = Color(0xfff5f8ff),
      secondary = Color(0xffb9c8de);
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
    fontWeight: FontWeight.w700,
  );
  static const mist = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xe0070d1b),
      Color(0x19070d1b),
      Color(0x21070d1b),
      Color(0xd6070d1b),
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
      return _Parallax(d, card!);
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
  Widget build(BuildContext context) => Center(
    child: AnimatedBuilder(
      animation: controller,
      builder: (_, c) {
        final page =
            controller.positions.length == 1 &&
                controller.position.hasContentDimensions
            ? controller.page ?? 0.0
            : 0.0;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++)
              Semantics(
                button: true,
                label: 'Рекомендация ${i + 1}',
                selected: page.round() == i,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (controller.positions.length == 1)
                      controller.animateToPage(
                        i,
                        duration: const Duration(milliseconds: 360),
                        curve: Curves.easeOutCubic,
                      );
                  },
                  child: SizedBox(
                    width: 28,
                    height: 42,
                    child: Center(
                      child: page.round() == i
                          ? Transform.translate(
                              offset: Offset((page - i) * 28, 0),
                              child: Transform.rotate(
                                angle: page * .7,
                                child: Transform.scale(
                                  scale: 1 - (page - i).abs() * .6,
                                  child: const Flake(21, branch: true),
                                ),
                              ),
                            )
                          : CircleAvatar(
                              radius: 2.6,
                              backgroundColor:
                                  Theme.of(context).brightness ==
                                      Brightness.light
                                  ? dayAccent
                                  : snowDay.value
                                  ? Colors.black26
                                  : Colors.white30,
                            ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class AuroraLoading extends StatelessWidget {
  final double height;
  const AuroraLoading(this.height, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: snowDay.value
        ? const BoxDecoration(color: Color(0xffe1f3ff))
        : const BoxDecoration(gradient: Aurora.aurora),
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

class Flake extends StatelessWidget {
  final double size;
  final bool branch;
  const Flake(this.size, {this.branch = false, super.key});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [Color(0x5565ccff), Colors.transparent]),
    ),
    child: SvgPicture.asset(
      'assets/frost${branch ? 2 : 1}.svg',
      colorFilter: Theme.of(context).brightness == Brightness.light
          ? const ColorFilter.mode(Color(0xff167bd0), BlendMode.srcIn)
          : null,
      width: size,
      height: size,
    ),
  );
}

class FrostRating extends StatelessWidget {
  final Object? score;
  const FrostRating(this.score, {super.key});
  @override
  Widget build(BuildContext context) => score == null || score == 0
      ? const SizedBox.shrink()
      : box(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, size: 17, color: gold),
              const SizedBox(width: 3),
              Text(
                '$score',
                style: caption.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          color: Colors.black54,
          pad: 5,
          radius: 10,
        );
}
