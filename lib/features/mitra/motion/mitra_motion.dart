import 'package:flutter/material.dart';

class MitraStatusTransition extends StatelessWidget {
  const MitraStatusTransition({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    const curve = Cubic(0.2, 0, 0, 1);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      switchInCurve: curve,
      transitionBuilder: (child, animation) => ExcludeSemantics(
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: child,
    );
  }
}
