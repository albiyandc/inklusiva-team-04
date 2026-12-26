import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'mitra/mitra_surface_page.dart';
import 'mitra/mitra_theme.dart';

class SettingsHeader extends StatelessWidget implements PreferredSizeWidget {
  const SettingsHeader({super.key, required this.onBack});
  final VoidCallback onBack;
  @override
  Size get preferredSize => const Size.fromHeight(64);
  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: 64,
    centerTitle: true,
    backgroundColor: mitraSurface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    leading: IconButton(
      tooltip: 'Kembali',
      onPressed: onBack,
      icon: const Icon(PhosphorIconsRegular.arrowLeft),
    ),
    title: Text('Pengaturan', style: Theme.of(context).textTheme.titleMedium),
  );
}

class AccountSettings extends StatelessWidget {
  const AccountSettings({
    super.key,
    required this.role,
    required this.edit,
    required this.location,
    required this.logout,
    this.reset,
    this.name,
    this.email,
    this.phone,
    this.address,
  });
  final String role;
  final String? name, email, phone, address;
  final VoidCallback edit, location, logout;
  final VoidCallback? reset;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (name != null) ...[
        Text(name!, style: Theme.of(context).textTheme.titleLarge),
        if (email != null)
          SelectableText(email!, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 20),
      ],
      _group(context, role, [
        _row(
          context,
          PhosphorIconsRegular.user,
          'Edit profil',
          edit,
          key: const ValueKey('customer_edit_profile_button'),
          detail: phone,
        ),
        _row(
          context,
          PhosphorIconsRegular.mapPin,
          'Perbarui lokasi',
          location,
          key: const ValueKey('customer_update_location_button'),
          detail: address,
        ),
      ]),
      const SizedBox(height: 24),
      _group(context, 'Sesi', [
        if (reset != null)
          _row(
            context,
            PhosphorIconsRegular.arrowCounterClockwise,
            'Reset pesanan demo',
            reset!,
          ),
        _row(
          context,
          PhosphorIconsRegular.signOut,
          'Keluar',
          logout,
          key: const ValueKey('logout_button'),
          exit: true,
        ),
      ]),
    ],
  );

  Widget _group(BuildContext context, String label, List<Widget> rows) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Semantics(
              header: true,
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: mitraMuted),
              ),
            ),
          ),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (index, row) in rows.indexed) ...[
                  if (index > 0)
                    const Divider(
                      indent: 16,
                      endIndent: 16,
                      height: 1,
                      color: Color(0xffd5e1de),
                    ),
                  row,
                ],
              ],
            ),
          ),
        ],
      );

  Widget _row(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback action, {
    Key? key,
    String? detail,
    bool exit = false,
  }) {
    final theme = Theme.of(context);
    final color = exit ? theme.colorScheme.error : mitraInk;
    return Semantics(
      button: true,
      child: InkWell(
        key: key,
        onTap: action,
        focusColor: mitraMint,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 23, color: color),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: color,
                        ),
                      ),
                      if (detail != null && detail.isNotEmpty)
                        Text(
                          detail,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: mitraMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!exit) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 18,
                    color: mitraMuted,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
