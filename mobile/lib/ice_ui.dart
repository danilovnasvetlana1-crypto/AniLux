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
              colors: Theme.of(context).brightness == Brightness.light
                  ? (lit
                        ? const [Color(0xffb6e7ff), Color(0xffd5eeff)]
                        : const [Colors.white, Color(0xffe7f3ff)])
                  : lit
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
  Widget build(BuildContext context) => const SizedBox(
    height: 12,
    child: Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: double.infinity,
          height: 7,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  Color(0x2865ccff),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          width: double.infinity,
          height: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  Color(0xff65ccff),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Icon(Icons.ac_unit, size: 11, color: Color(0xffa4e6ff)),
      ],
    ),
  );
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
