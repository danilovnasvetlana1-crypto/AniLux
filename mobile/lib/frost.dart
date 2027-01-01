part of 'design.dart';

const ice = Color(0xff86daff);
const wash = LinearGradient(
  colors: [Color(0xff459dff), Color(0xff326eff), Color(0xff234ad9)],
);
Widget iceText(String text, TextStyle style) => ShaderMask(
  blendMode: BlendMode.srcIn,
  shaderCallback: (r) => const LinearGradient(
    colors: [Color(0xff8eeaff), Color(0xff68a3ff)],
  ).createShader(r),
  child: Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
);

class GlassAction extends StatefulWidget {
  final Widget child;
  final VoidCallback tap;
  final bool active, primary;
  final String label;
  final Color tint;
  final double size;
  const GlassAction(
    this.child,
    this.tap,
    this.label, {
    this.active = false,
    this.primary = false,
    this.tint = ice,
    this.size = 52,
    super.key,
  });
  @override
  State<GlassAction> createState() => _GlassAction();
}

class _GlassAction extends State<GlassAction> {
  bool down = false, hover = false;
  @override
  Widget build(BuildContext context) {
    final lit = widget.active || down || hover;
    final radius = BorderRadius.circular(widget.size * .32);
    final t = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return Tooltip(
      message: widget.label,
      child: AnimatedScale(
        scale: down ? 0.94 : 1,
        duration: t,
        child: AnimatedContainer(
          duration: t,
          height: widget.primary ? 56 : widget.size,
          width: widget.primary ? null : widget.size,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: widget.primary
                ? wash
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      lit
                          ? widget.tint.withAlpha(110)
                          : const Color(0xdd263f65),
                      const Color(0xe30c1933),
                    ],
                  ),
            border: Border.all(
              color: lit ? widget.tint : const Color(0x586fc8ff),
            ),
            boxShadow: [
              BoxShadow(
                color: widget.primary
                    ? const Color(0x703376ff)
                    : widget.tint.withAlpha(lit ? 63 : 14),
                blurRadius: widget.primary ? 21 : 13,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: radius,
              onTap: widget.tap,
              onHighlightChanged: (v) {
                if (mounted) setState(() => down = v);
              },
              onHover: (v) => setState(() => hover = v),
              child: Center(
                child: AnimatedSwitcher(
                  duration: t,
                  transitionBuilder: (c, a) =>
                      ScaleTransition(scale: a, child: c),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FrostSlide extends StatelessWidget {
  final PageController controller;
  final int index;
  final Widget child;
  const FrostSlide(this.controller, this.index, this.child, {super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: child,
    builder: (_, card) {
      final delta = (positionOf(controller) - index).clamp(-1.0, 1.0);
      final d = MediaQuery.disableAnimationsOf(context) ? 0.0 : delta.abs();
      return Transform.translate(
        offset: Offset(0, 8 * d),
        child: Transform.scale(
          scale: 1 - .08 * d,
          child: Opacity(
            opacity: 1 - .4 * d,
            child: Container(
              margin: const EdgeInsets.fromLTRB(5, 6, 5, 10),
              padding: const EdgeInsets.all(1),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    ice.withAlpha(155),
                    const Color(0x335d98fe),
                    ice.withAlpha(85),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color.fromARGB((60 * (1 - d)).round(), 38, 123, 255),
                    blurRadius: 26,
                  ),
                  const BoxShadow(
                    color: Colors.black38,
                    offset: Offset(0, 10),
                    blurRadius: 18,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(27),
                child: card,
              ),
            ),
          ),
        ),
      );
    },
  );
}

double positionOf(PageController c) =>
    c.hasClients && c.positions.length == 1 && c.position.hasContentDimensions
    ? c.page ?? 0
    : 0;

class FrostTrack extends StatelessWidget {
  final PageController controller;
  final int count;
  const FrostTrack(this.controller, this.count, {super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (_, child) => Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (int i = 0; i < count; i++)
            segment((1 - (positionOf(controller) - i).abs()).clamp(0.0, 1.0)),
        ],
      ),
    ),
  );
  Widget segment(double weight) => Container(
    width: 7 + 29 * weight,
    height: 5,
    margin: const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      gradient: LinearGradient(
        colors: [
          Color.lerp(Colors.white24, ice, weight)!,
          Color.lerp(Colors.white24, const Color(0xff397bff), weight)!,
        ],
      ),
      boxShadow: [
        BoxShadow(
          color: Color.fromARGB((185 * weight).round(), 38, 138, 255),
          blurRadius: 10,
        ),
      ],
    ),
  );
}
