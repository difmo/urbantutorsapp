import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/controllers/tutor_leads_controller.dart';
import 'package:urbantutorsapp/models/tutor_lead.dart';
import 'package:urbantutorsapp/screens/shared/lead_details.dart';
import 'package:urbantutorsapp/screens/tutor/lead_unlock.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_coins_screen.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// An open enquiry, where the tutor can pay coins for the contact number.
class LeadDetailPage extends StatefulWidget {
  final TutorLead enquiry;
  const LeadDetailPage({super.key, required this.enquiry});

  @override
  State<LeadDetailPage> createState() => _LeadDetailPageState();
}

class _LeadDetailPageState extends State<LeadDetailPage> {
  final TutorLeadsController _leads = Get.isRegistered<TutorLeadsController>()
      ? Get.find<TutorLeadsController>()
      : Get.put(TutorLeadsController());
  final _unlocking = false.obs;

  late final _info = LeadInfo(
    id: widget.enquiry.id,
    studentName: widget.enquiry.studentName,
    board: widget.enquiry.boardName,
    course: widget.enquiry.courseName,
    subject: widget.enquiry.subjectName,
    location: widget.enquiry.location,
    state: widget.enquiry.state,
    mode: widget.enquiry.mode,
    price: widget.enquiry.price,
    coins: widget.enquiry.coins,
    remark: widget.enquiry.remark,
    maxTutors: switch (int.tryParse(widget.enquiry.leadCount.trim()) ?? 0) {
      > 0 && final n => n,
      _ => 1,
    },
    date: widget.enquiry.createdAt,
  );

  @override
  void initState() {
    super.initState();
    final coins = Get.isRegistered<CoinsController>()
        ? Get.find<CoinsController>()
        : Get.put(CoinsController());
    WidgetsBinding.instance.addPostFrameCallback((_) => coins.refreshAll());
  }

  Future<void> _unlock() async {
    _unlocking.value = true;
    try {
      // The server masks the number until the lead is grabbed.
      await unlockLeadContact(context, widget.enquiry);
    } finally {
      _unlocking.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PageBar(
        'Lead #${widget.enquiry.id}',
        onCoinTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const TutorCoinsScreen())),
        actions: [
          IconButton(
              tooltip: 'Share lead',
              onPressed: _info.share,
              icon: const Icon(Icons.share_outlined)),
        ],
      ),
      body: Obx(() {
        final grabbed = _leads.grabbedFor(widget.enquiry.id);
        return LeadDetailsBody(
          _info,
          status: grabbed == null ? null : 'Connected',
          extra: grabbed == null
              ? null
              : TextButton(
                  style:
                      TextButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () => declineLead(
                      context, _leads, grabbed.grabLeadId.toString()),
                  child: const Text('Decline lead'),
                ),
        );
      }),
      bottomNavigationBar: ActionBar(
        child: Obx(() {
          final connected = _leads.grabbedFor(widget.enquiry.id) != null;
          final coins = num.tryParse(widget.enquiry.coins.trim()) ?? 0;
          return SubmitButton(
            connected
                ? 'Call student'
                : coins > 0
                    ? 'Unlock number for ${Fmt.number(coins)} coins'
                    : 'Unlock number',
            busy: _unlocking.value,
            onPressed: _unlock,
          );
        }),
      ),
    );
  }
}
