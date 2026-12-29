import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';

import 'basics.dart';
import 'format.dart';

/// The user's coin balance. Tapping it opens their wallet.
class CoinPill extends StatelessWidget {
  const CoinPill({super.key, this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<CoinsController>()) return const SizedBox.shrink();
    final coins = Get.find<CoinsController>();
    return Obx(() {
      final wallet = coins.myCoins.value;
      final label = wallet == null
          ? 'Wallet'
          : wallet.available > 0
              ? Fmt.number(wallet.available.truncate())
              : 'Add coins';
      return Semantics(
        button: onTap != null,
        label: wallet == null || wallet.available <= 0
            ? label
            : '$label coins, open wallet',
        excludeSemantics: true,
        child: Material(
          color: AppColors.coinSoft,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 12, 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.toll_outlined,
                      size: 18, color: AppColors.coin),
                  const SizedBox(width: 6),
                  Text(label,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall!
                          .copyWith(color: AppColors.coin, fontSize: 13)),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton();

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Menu',
        icon: const Icon(Icons.menu),
        onPressed: () => Scaffold.maybeOf(context)?.openEndDrawer(),
      );
}

/// Title bar of every page below a dashboard.
class PageBar extends StatelessWidget implements PreferredSizeWidget {
  const PageBar(
    this.title, {
    super.key,
    this.onCoinTap,
    this.actions = const [],
    this.menu = false,
    this.bottom,
  });

  final String title;

  /// Shows the coin balance, opening the wallet through this.
  final VoidCallback? onCoinTap;
  final List<Widget> actions;

  /// Shows the button that opens the page's end drawer.
  final bool menu;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      titleSpacing: Navigator.canPop(context) ? 0 : AppSpace.page,
      bottom: bottom,
      shape: bottom == null ? null : const Border(),
      actions: [
        if (onCoinTap != null) Center(child: CoinPill(onTap: onCoinTap)),
        ...actions,
        if (menu) const _MenuButton() else const SizedBox(width: 12),
      ],
    );
  }
}

/// Title bar of the three dashboards: who is logged in, coins and the menu.
class AccountBar extends StatelessWidget implements PreferredSizeWidget {
  const AccountBar({
    super.key,
    required this.name,
    this.image,
    required this.onCoinTap,
    this.onProfileTap,
  });

  final String name;
  final String? image;
  final VoidCallback onCoinTap;
  final VoidCallback? onProfileTap;

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: AppSpace.page,
      shape: const Border(),
      title: InkWell(
        onTap: onProfileTap,
        borderRadius: BorderRadius.circular(8),
        child: Row(
          children: [
            AppAvatar(name: name, image: image),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_greeting(),
                      maxLines: 1,
                      style: text.bodySmall!.copyWith(fontSize: 12)),
                  Text(Fmt.title(name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
      actions: [
        Center(child: CoinPill(onTap: onCoinTap)),
        const _MenuButton(),
        const SizedBox(width: 4),
      ],
    );
  }
}
