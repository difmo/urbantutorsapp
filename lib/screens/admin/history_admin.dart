import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/controllers/lead_controller.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Figures about a bureau's coins and leads.
class HistoryAdmin extends StatefulWidget {
  const HistoryAdmin({super.key});

  @override
  State<HistoryAdmin> createState() => _HistoryAdminState();
}

class _HistoryAdminState extends State<HistoryAdmin> {
  final LeadController _leads = Get.isRegistered<LeadController>()
      ? Get.find<LeadController>()
      : Get.put(LeadController());
  final CoinsController _coins = Get.isRegistered<CoinsController>()
      ? Get.find<CoinsController>()
      : Get.put(CoinsController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() =>
      Future.wait([_leads.fetchLeads(), _coins.fetchMyCoins()]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageBar('Reports'),
      body: PageWidth(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: Obx(() {
            final wallet = _coins.myCoins.value;
            final leads = _leads.studentLeads;
            if ((_leads.isLoading.value || _coins.loadingMyCoins.value) &&
                wallet == null &&
                leads.isEmpty) {
              return const LoadingList();
            }
            final now = DateTime.now();
            final thisMonth = leads
                .where((l) =>
                    l.createdAt?.year == now.year &&
                    l.createdAt?.month == now.month)
                .length;
            final online =
                leads.where((l) => l.mode.toLowerCase() == 'online').length;
            final payments = _coins.txns.take(10).toList();
            String coins(double? v) =>
                v == null ? '–' : Fmt.number(v.truncate());

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                const SectionHeading('Leads you posted'),
                _Figure('Total', '${leads.length}'),
                _Figure('This month', '$thisMonth'),
                _Figure('Online', '$online'),
                _Figure('Offline', '${leads.length - online}'),
                const SectionHeading('Coins'),
                if (_coins.myCoinsError.value.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(_coins.myCoinsError.value,
                        style: const TextStyle(color: AppColors.danger)),
                  ),
                _Figure('Available', coins(wallet?.available)),
                _Figure('Spent', coins(wallet?.spent)),
                _Figure('Total added', coins(wallet?.total)),
                const SectionHeading('Recent coin purchases'),
                if (payments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text('You haven’t bought coins yet.',
                        style: TextStyle(color: AppColors.textMuted)),
                  ),
                for (final t in payments)
                  ListTile(
                    title: Text('${Fmt.number(t.coins)} coins'),
                    subtitle: Text(Fmt.join([
                      Fmt.dateTime(t.createdAt),
                      if (t.status != 1) 'Not completed',
                    ])),
                    trailing: Text(Fmt.rupees(t.finalAmount),
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border))),
      child: Row(children: [
        Expanded(
            child: Text(label,
                style: text.bodyMedium!.copyWith(color: AppColors.textMuted))),
        Text(value, style: text.titleMedium),
      ]),
    );
  }
}
