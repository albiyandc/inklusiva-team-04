import 'package:flutter/material.dart';

import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';

class CustomerSurfacePage extends StatelessWidget {
  const CustomerSurfacePage({
    super.key,
    required this.title,
    required this.children,
    this.kicker,
    this.footer,
    this.onBack,
  });

  final String title;
  final List<Widget> children;
  final String? kicker;
  final Widget? footer;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Theme(
    data: mitraTheme(),
    child: Builder(
      builder: (context) => MitraSurfacePage(
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            if (onBack != null ||
                (ModalRoute.of(context)?.canPop ?? false)) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  onPressed: onBack ?? () => Navigator.maybePop(context),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 44),
                    backgroundColor: mitraTonal,
                    foregroundColor: mitraTealDark,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Kembali'),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            if (kicker != null) ...[
              const SizedBox(height: 4),
              Text(
                kicker!,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: mitraTeal),
              ),
            ],
            const SizedBox(height: 16),
            ...children,
          ],
        ),
        footer: footer ?? const SizedBox.shrink(),
      ),
    ),
  );
}

class CustomerPanel extends StatelessWidget {
  const CustomerPanel({
    super.key,
    required this.child,
    this.color = Colors.white,
  });

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

class CustomerSummaryRow extends StatelessWidget {
  const CustomerSummaryRow({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 3),
        SelectableText(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}
