import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app_theme.dart';

const registrationSteps = ['Akun', 'Profil', 'Tinjau'];

class RegistrationProgress extends StatelessWidget {
  const RegistrationProgress({
    super.key,
    required this.current,
    this.vertical = false,
  });

  final int current;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final items = List<Widget>.generate(registrationSteps.length, (index) {
      final complete = index < current;
      final active = index == current;
      final labelColor = vertical
          ? (active ? Colors.white : BrandColors.paleGreen)
          : (active ? BrandColors.ink : BrandColors.muted);
      final indicator = Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? BrandColors.gold
              : complete
              ? BrandColors.paleGreen
              : Colors.transparent,
          shape: BoxShape.circle,
          border: active || complete
              ? null
              : Border.all(
                  color: vertical ? BrandColors.paleGreen : BrandColors.border,
                ),
        ),
        child: complete
            ? const Icon(
                PhosphorIconsRegular.check,
                size: 16,
                color: BrandColors.green,
              )
            : Text(
                '${index + 1}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: active
                      ? BrandColors.ink
                      : vertical
                      ? BrandColors.paleGreen
                      : BrandColors.muted,
                ),
              ),
      );
      return Semantics(
        label:
            'Tahap ${index + 1} dari ${registrationSteps.length}: ${registrationSteps[index]}, ${active
                ? 'aktif'
                : complete
                ? 'selesai'
                : 'belum diisi'}',
        excludeSemantics: true,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: vertical ? 14 : 0),
          child: Row(
            children: [
              indicator,
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  registrationSteps[index],
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: vertical ? 16 : 13,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: labelColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
    return vertical
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: items)
        : Row(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0) const SizedBox(width: 10),
                Expanded(child: items[index]),
              ],
            ],
          );
  }
}

class RegistrationIntro extends StatelessWidget {
  const RegistrationIntro({super.key, required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: BrandColors.green,
      child: Padding(
        padding: const EdgeInsets.all(44),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              appName,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'LAYANAN DARI REKAN DIFABEL',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: BrandColors.goldOnDark,
              ),
            ),
            const SizedBox(height: 68),
            const Text(
              'Keahlian Anda,',
              style: TextStyle(
                fontSize: 36,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const Text(
              'manfaat untuk\nsesama.',
              style: TextStyle(
                fontSize: 36,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: BrandColors.goldOnDark,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Daftar sebagai mitra difabel dan tawarkan layanan sesuai keahlian Anda.',
              style: TextStyle(
                fontSize: 17,
                height: 1.6,
                color: BrandColors.paleGreen,
              ),
            ),
            const SizedBox(height: 40),
            RegistrationProgress(current: step, vertical: true),
            const SizedBox(height: 56),
            const Divider(color: BrandColors.border),
            const SizedBox(height: 16),
            Text.rich(
              const TextSpan(
                children: [
                  TextSpan(
                    text: 'Pesan layanannya.\n',
                    style: TextStyle(
                      color: BrandColors.goldOnDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(text: 'Dapat manfaatnya. '),
                  TextSpan(
                    text: 'Bagi berkahnya.',
                    style: TextStyle(
                      color: BrandColors.goldOnDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              style: const TextStyle(
                fontSize: 14,
                height: 1.6,
                color: BrandColors.paleGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Semantics(label: label, child: child),
        ],
      ),
    );
  }
}

class RegistrationSummary extends StatelessWidget {
  const RegistrationSummary({super.key, required this.values});
  final Map<String, String> values;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: values.entries
          .map(
            (entry) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.key,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: BrandColors.muted),
                  ),
                  const SizedBox(height: 3),
                  SelectableText(
                    entry.value,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
