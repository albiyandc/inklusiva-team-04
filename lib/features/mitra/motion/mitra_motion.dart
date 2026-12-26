import 'package:flutter/material.dart';

const surfaceDuration = Duration(milliseconds: 220);
const surfaceCurve = Curves.easeOutCubic;

Widget _reveal(Widget child, double value) => Transform.translate(
  offset: Offset(0, 10 * (1 - value)),
  child: Opacity(opacity: value, alwaysIncludeSemantics: true, child: child),
);

// Keep one live form during transitions so focus and validation stay on it.
class SurfaceReveal extends StatelessWidget {
  const SurfaceReveal({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final entering =
        ModalRoute.of(context)?.animation?.status == AnimationStatus.forward;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: entering ? 1.0 : 0.0, end: 1.0),
      duration: surfaceDuration,
      curve: surfaceCurve,
      builder: (_, value, content) => _reveal(content!, value),
      child: child,
    );
  }
}

class SurfaceTransitions extends PageTransitionsBuilder {
  const SurfaceTransitions();

  @override
  Duration get transitionDuration => surfaceDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context) || route.isFirst) return child;
    return AnimatedBuilder(
      animation: animation,
      builder: (_, content) =>
          _reveal(content!, surfaceCurve.transform(animation.value)),
      child: child,
    );
  }
}

class MitraStatusTransition extends StatelessWidget {
  const MitraStatusTransition({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: SurfaceReveal(key: child.key, child: child),
  );
}
