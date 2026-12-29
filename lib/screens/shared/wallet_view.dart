import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/models/coin_package.dart';
import 'package:urbantutorsapp/models/my_coins.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Coin balance, packs to buy and past payments. Used by every role.
class WalletView extends StatefulWidget {
  const WalletView({super.key});

  @override
  State<WalletView> createState() => _WalletViewState();
}

class _WalletViewState extends State<WalletView> {
  final CoinsController _c = Get.isRegistered<CoinsController>()
      ? Get.find<CoinsController>()
      : Get.put(CoinsController());

  @override
  void initState() {
    super.initState();
    // Avoid updating Rx during the first build
    WidgetsBinding.instance.addPostFrameCallback((_) => _c.refreshAll());
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: _c.refreshAll,
      child: PageWidth(
        child: Obx(() {
          final wallet = _c.myCoins.value;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your balance',
                        style: text.bodyMedium!
                            .copyWith(color: AppColors.textMuted)),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        text: wallet == null
                            ? '–'
                            : Fmt.number(wallet.available.truncate()),
                        children: [
                          TextSpan(text: ' coins', style: text.titleMedium)
                        ],
                      ),
                      style: text.headlineMedium!.copyWith(fontSize: 34),
                    ),
                    if (wallet != null && wallet.spent > 0)
                      Text(
                          '${Fmt.number(wallet.spent.truncate())} spent so far',
                          style: text.bodySmall),
                  ],
                ),
              ),
              const SectionHeading('Buy coins'),
              if (_c.coins.isNotEmpty)
                for (final p in _c.coins) ...[
                  _PackRow(pack: p, onTap: () => _checkout(p)),
                  const Divider(indent: 16),
                ]
              else if (_c.loadingCoins.value)
                const LoadingList(rows: 3)
              else if (_c.errorMessage.isNotEmpty)
                MessageView.error(
                    message: _c.errorMessage.value, onRetry: _c.fetchCoins)
              else
                const _Quiet('No coin packs are on sale right now.'),
              const SectionHeading('Payments'),
              if (_c.txns.isNotEmpty)
                for (final t in _c.txns) ...[
                  _PaymentRow(t),
                  const Divider(indent: 16),
                ]
              else if (_c.loadingMyCoins.value)
                const LoadingList(rows: 2)
              else if (_c.myCoinsError.isNotEmpty)
                MessageView.error(
                    message: _c.myCoinsError.value, onRetry: _c.fetchMyCoins)
              else
                const _Quiet('Coins you buy will be listed here.'),
            ],
          );
        }),
      ),
    );
  }

  void _checkout(CoinPackage p) {
    final off = p.baseAmount - p.effectiveAmount;
    String money(double v) => '₹${v.toStringAsFixed(2)}';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) {
        final text = Theme.of(sheet).textTheme;
        Widget row(String a, String b, {TextStyle? style}) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(
                    child: Text(a,
                        style: style ??
                            text.bodyMedium!
                                .copyWith(color: AppColors.textMuted))),
                Text(b, style: style ?? text.bodyMedium),
              ]),
            );
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${Fmt.number(p.coins)} coins', style: text.headlineSmall),
                const SizedBox(height: 12),
                row('Price', money(p.baseAmount)),
                if (off > 0) row('Discount', '-${money(off)}'),
                row('GST (12%)', money(p.gst)),
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider()),
                row('Total', money(p.total), style: text.titleMedium),
                const SizedBox(height: 16),
                Obx(() => SubmitButton(
                      'Pay ${money(p.total)}',
                      busy: _c.isCreatingOrder.value,
                      onPressed: () {
                        Navigator.pop(sheet);
                        _c.startRazorpayCheckout(context, p);
                      },
                    )),
                const SizedBox(height: 10),
                Text('Secure payment by Razorpay',
                    textAlign: TextAlign.center, style: text.bodySmall),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PackRow extends StatelessWidget {
  const _PackRow({required this.pack, required this.onTap});
  final CoinPackage pack;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final discounted = pack.effectiveAmount < pack.baseAmount;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const Icon(Icons.toll_outlined, color: AppColors.coin),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('${Fmt.number(pack.coins)} coins',
                          style: text.titleMedium),
                      if (discounted)
                        StatusBadge(
                            pack.hasPercentOffer
                                ? '${pack.discountPercentage}% off'
                                : 'Save ${Fmt.rupees(pack.flatOff)}',
                            tone: Tone.success),
                    ],
                  ),
                  if (pack.description.trim().isNotEmpty)
                    Text(pack.description.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Fmt.rupees(pack.effectiveAmount),
                    style: text.titleMedium!
                        .copyWith(color: AppColors.primaryColor)),
                if (discounted)
                  Text(Fmt.rupees(pack.baseAmount),
                      style: text.bodySmall!
                          .copyWith(decoration: TextDecoration.lineThrough)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow(this.tx);
  final CoinTxn tx;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final paid = tx.status == 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${Fmt.number(tx.coins)} coins', style: text.titleSmall),
                Text(Fmt.dateTime(tx.createdAt), style: text.bodySmall),
                if ((tx.orderId ?? '').isNotEmpty)
                  Text('Order ${tx.orderId}',
                      style: text.bodySmall!.copyWith(fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Fmt.rupees(tx.finalAmount), style: text.titleSmall),
              const SizedBox(height: 4),
              StatusBadge(paid ? 'Paid' : 'Not completed',
                  tone: paid ? Tone.success : Tone.danger),
            ],
          ),
        ],
      ),
    );
  }
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Text(message,
            style: Theme.of(context)
                .textTheme
                .bodyMedium!
                .copyWith(color: AppColors.textMuted)),
      );
}
