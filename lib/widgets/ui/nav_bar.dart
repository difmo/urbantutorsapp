import 'package:flutter/material.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';

class NavItem {
  const NavItem(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Bottom navigation of the dashboards.
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: BottomNavigationBar(
          currentIndex: index,
          onTap: onTap,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          backgroundColor: AppColors.surface,
          selectedItemColor: AppColors.primaryColor,
          unselectedItemColor: AppColors.textMuted,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          items: [
            for (final i in items)
              BottomNavigationBarItem(
                icon: Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Icon(i.icon, size: 24)),
                activeIcon: Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Icon(i.selectedIcon, size: 24)),
                label: i.label,
              ),
          ],
        ),
      ),
    );
  }
}
