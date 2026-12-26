import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

class AccountNavigation extends StatelessWidget {
  const AccountNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.role,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final String role;

  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selectedIndex,
    onDestinationSelected: onSelect,
    destinations: [
      NavigationDestination(
        key: ValueKey('${role}_nav_home'),
        icon: const Icon(PhosphorIconsRegular.house),
        selectedIcon: const Icon(PhosphorIconsFill.house),
        label: 'Beranda',
      ),
      NavigationDestination(
        key: ValueKey('${role}_nav_history'),
        icon: const Icon(PhosphorIconsRegular.receipt),
        selectedIcon: const Icon(PhosphorIconsFill.receipt),
        label: 'Riwayat',
      ),
      NavigationDestination(
        key: ValueKey('${role}_nav_settings'),
        icon: const Icon(PhosphorIconsRegular.gear),
        selectedIcon: const Icon(PhosphorIconsFill.gear),
        label: 'Pengaturan',
      ),
    ],
  );
}
