import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/get_pro_membership_controller.dart';
import 'package:urbantutorsapp/screens/tutor/pro_offer.dart';
import 'package:urbantutorsapp/screens/tutor/pro_plan_picker.dart';
import 'package:urbantutorsapp/screens/tutor/support_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_coins_screen.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class GetProMembership extends StatefulWidget {
  const GetProMembership({super.key});

  @override
  State<GetProMembership> createState() => _GetProMembershipState();
}

class _GetProMembershipState extends State<GetProMembership> {
  final GetProMembershipController _g =
      Get.isRegistered<GetProMembershipController>()
          ? Get.find<GetProMembershipController>()
          : Get.put(GetProMembershipController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _g.load());
  }

  Future<void> _buy() async {
    final planId = await pickProPlan(context);
    if (planId != null) await _g.buy(subscriptionPlanId: planId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PageBar(
        'Pro membership',
        onCoinTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const TutorCoinsScreen())),
      ),
      body: Obx(() {
        if (_g.isLoading.value) return const LoadingList(rows: 3);
        if (_g.error.isNotEmpty) {
          return MessageView.error(message: _g.error.value, onRetry: _g.load);
        }
        return _g.hasPro.value
            ? _Membership(details: Map.of(_g.details), onRefresh: _g.load)
            : ProOffer(busy: _g.isPurchasing.value, onBuy: _buy);
      }),
    );
  }
}

class _Membership extends StatelessWidget {
  const _Membership({required this.details, required this.onRefresh});
  final Map<String, dynamic> details;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    String date(Object? v) {
      final raw = (v ?? '').toString();
      final parsed = DateTime.tryParse(raw);
      return parsed == null ? raw : Fmt.date(parsed);
    }

    final status = details['status'];
    final active = status == 1 || status == '1' || status == true;
    final plan = details['plan_name'] ??
        details['subscription_name'] ??
        'Pro membership';
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: PageWidth(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(active ? 'Active' : 'Inactive',
                  tone: active ? Tone.success : Tone.danger),
            ),
            const SizedBox(height: 10),
            Text('$plan', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            const Divider(),
            DetailRow('Started',
                date(details['start_date'] ?? details['created_at'])),
            DetailRow(
                'Ends', date(details['end_date'] ?? details['expires_at'])),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.support_agent),
              title: const Text('Get help with your membership'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Get.to(() => const SupportTutor(showAppBar: true)),
            ),
          ],
        ),
      ),
    );
  }
}
