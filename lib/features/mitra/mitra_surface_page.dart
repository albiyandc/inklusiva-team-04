import 'package:flutter/material.dart';

const mitraMint = Color(0xFFA7F3D0);
const mitraTealDark = Color(0xFF004D45);
const mitraTonal = Color(0xFFDFECE9);
const mitraInk = Color(0xFF0F1716);
const mitraMuted = Color(0xFF33413F);

class MitraSurfacePage extends StatelessWidget {
  const MitraSurfacePage({
    super.key,
    required this.content,
    required this.footer,
    this.scrollController,
    this.footerInset = 28,
  });

  final Widget content;
  final Widget footer;
  final ScrollController? scrollController;
  final double footerInset;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: CustomScrollView(
            controller: scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(child: content),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 24, 20, footerInset),
                    child: SizedBox(width: double.infinity, child: footer),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class MitraTitle extends StatelessWidget {
  const MitraTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(
        color: mitraInk,
        fontFamily: 'Plus Jakarta Sans',
        fontSize: 32,
        fontWeight: FontWeight.w600,
        height: 38 / 32,
        letterSpacing: -.25,
      ),
    ),
  );
}

ButtonStyle mitraPill(
  Color background,
  Color foreground, {
  double height = 56,
}) => FilledButton.styleFrom(
  backgroundColor: background,
  foregroundColor: foreground,
  minimumSize: Size(48, height),
  visualDensity: VisualDensity.standard,
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  shape: const StadiumBorder(),
);
