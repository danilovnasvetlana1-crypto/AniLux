part of 'design.dart';

const ice = Aurora.light;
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
    final light = Theme.of(context).brightness == Brightness.light;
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
                ? light
                      ? const LinearGradient(
                          colors: [Color(0xff146cdc), Color(0xff2447cf)],
                        )
                      : wash
                : light
                ? LinearGradient(
                    colors: [
                      Colors.white,
                      lit ? const Color(0xffbdeaff) : const Color(0xffe5f4ff),
                    ],
                  )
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
              color: light
                  ? const Color(0xffaed6fe)
                  : lit
                  ? widget.tint
                  : const Color(0x20ffffff),
            ),
            boxShadow: [
              BoxShadow(
                color: widget.primary
                    ? const Color(0x703376ff)
                    : widget.tint.withAlpha(lit ? 63 : 14),
                blurRadius: light
                    ? 6
                    : widget.primary
                    ? 21
                    : 13,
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
                  child: IconTheme(
                    data: IconThemeData(
                      color: light && !widget.primary ? dayInk : Colors.white,
                    ),
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(color: Colors.white),
                      child: widget.child,
                    ),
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

Widget luxWordmark(BuildContext context) {
  const style = TextStyle(fontFamily: 'Dela', fontSize: 18);
  final light = Theme.of(context).brightness == Brightness.light;
  return Semantics(
    container: true,
    label: 'AniLux',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Ani',
          style: style.copyWith(color: light ? dayInk : Colors.white),
        ),
        if (light)
          Text('Lux', style: style.copyWith(color: dayAccent))
        else
          iceText('Lux', style),
      ],
    ),
  );
}
