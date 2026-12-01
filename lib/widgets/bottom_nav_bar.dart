import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class NavItemData {
  const NavItemData({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const List<NavItemData> kMainNavItems = <NavItemData>[
  NavItemData(
    label: 'Beranda',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
  ),
  NavItemData(
    label: 'Latihan',
    icon: Icons.sports_gymnastics_outlined,
    activeIcon: Icons.sports_gymnastics_rounded,
  ),
  NavItemData(
    label: 'Aktivitas',
    icon: Icons.bar_chart_outlined,
    activeIcon: Icons.bar_chart_rounded,
  ),
  NavItemData(
    label: 'Profil',
    icon: Icons.account_circle_outlined,
    activeIcon: Icons.account_circle_rounded,
  ),
];

/// Navigation bar 4 destinasi dengan indikator pil coral, tinggi 80dp.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainer,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 76,
          child: Row(
            children: <Widget>[
              for (int i = 0; i < kMainNavItems.length; i++)
                Expanded(
                  child: _NavDestination(
                    item: kMainNavItems[i],
                    active: i == currentIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavDestination extends StatelessWidget {
  const _NavDestination({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final NavItemData item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = active ? AppColors.primary : AppColors.onSurfaceVariant;

    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        onTap: onTap,
        hoverColor: AppColors.surfaceContainerHigh,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              width: 54,
              height: 28,
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primary.withValues(alpha: 0.18)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(
                active ? item.activeIcon : item.icon,
                size: 21,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              style: AppText.labelSm.copyWith(
                fontSize: 11,
                letterSpacing: 0,
                color: active ? AppColors.onSurface : AppColors.onSurfaceVariant,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
