import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';

typedef CustomerSurfacePage = AccountSurfacePage;

class AccountSurfacePage extends StatelessWidget {
  const AccountSurfacePage({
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
            const SizedBox(height: 19),
            if (onBack != null ||
                (ModalRoute.of(context)?.canPop ?? false)) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Tooltip(
                  message: MaterialLocalizations.of(context).backButtonTooltip,
                  excludeFromSemantics: true,
                  child: FilledButton.tonalIcon(
                    onPressed: onBack ?? () => Navigator.maybePop(context),
                    style: mitraPill(mitraTonal, mitraInk, height: 44),
                    icon: const Icon(PhosphorIconsRegular.arrowLeft, size: 18),
                    label: const Text('Kembali'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            MitraTitle(title),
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
