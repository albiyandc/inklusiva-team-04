import 'package:flutter/material.dart';
import '../mitra/mitra_theme.dart';

class SignupProgress extends StatelessWidget {
  const SignupProgress(this.step, {super.key});
  final int step;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: (step - 1) / 4, end: step / 4),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
    builder: (_, value, _) => LinearProgressIndicator(
      value: value,
      semanticsLabel: 'Pendaftaran, langkah $step dari 4',
      color: mitraTeal,
      backgroundColor: const Color(0xFFCFE1DC),
      minHeight: 5,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}
