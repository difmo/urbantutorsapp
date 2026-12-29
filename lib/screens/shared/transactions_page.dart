import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/transaction_controller.dart';
import 'package:urbantutorsapp/models/transaction_models.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Coins added and spent by the logged-in user, for every role.
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final TransactionController _t = Get.isRegistered<TransactionController>()
      ? Get.find<TransactionController>()
      : Get.put(TransactionController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _t.bootstrap());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageBar('Transactions'),
      body: PageWidth(
        child: Obx(() {
          if (_t.isLoading.value && _t.items.isEmpty) {
            return const LoadingList();
          }
          if (_t.error.value.isNotEmpty) {
            return MessageView.error(
                message: _t.error.value, onRetry: _t.bootstrap);
          }
          final items = _t.items;
          return RefreshIndicator(
            onRefresh: _t.refreshAll,
            child: items.isEmpty
                ? const MessageView(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions yet',
                    message: 'Coins you add or spend will be listed here.',
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: items.length + 1,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (_, i) => i == 0
                        ? _Summary(added: _t.totalCredit, spent: _t.totalDebit)
                        : _TransactionRow(items[i - 1]),
                  ),
          );
        }),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.added, required this.spent});
  final double added;
  final double spent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget figure(String label, double v) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text.bodySmall),
              Text(Fmt.number(v), style: text.titleLarge),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.all(AppSpace.page),
      child: Row(children: [
        figure('Coins added', added),
        figure('Coins spent', spent),
      ]),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow(this.item);
  final TransactionEntry item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final added = item.isCredit;
    final date = DateTime.tryParse(item.createdAt);
    final reference = Fmt.join([
      if ((item.grabLeadId ?? 0) > 0) 'Lead #${item.grabLeadId}',
      if ((item.studentGetCourseId ?? 0) > 0)
        'Course #${item.studentGetCourseId}',
      if ((item.transactionsId ?? 0) > 0) 'Payment #${item.transactionsId}',
    ]);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    item.reason.isEmpty
                        ? (added ? 'Coins added' : 'Coins spent')
                        : item.reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall),
                const SizedBox(height: 2),
                Text(date == null ? item.createdAt : Fmt.dateTime(date),
                    style: text.bodySmall),
                if (reference.isNotEmpty)
                  Text(reference,
                      style: text.bodySmall!.copyWith(fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '${added ? '+' : '−'}${Fmt.number(added ? item.credit : item.debit)}',
            semanticsLabel: added
                ? '${item.credit} coins added'
                : '${item.debit} coins spent',
            style: text.titleMedium!
                .copyWith(color: added ? AppColors.success : null),
          ),
        ],
      ),
    );
  }
}
