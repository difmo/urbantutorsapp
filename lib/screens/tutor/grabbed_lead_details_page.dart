import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:urbantutorsapp/controllers/tutor_leads_controller.dart';
import 'package:urbantutorsapp/models/grabbed_lead_model.dart';
import 'package:urbantutorsapp/screens/shared/lead_details.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_coins_screen.dart';
import 'package:urbantutorsapp/utils/support_contact.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// A lead this tutor has unlocked, with ways to reach the student.
class GrabbedLeadDetailsPage extends StatelessWidget {
  final GrabLead enquiry;
  const GrabbedLeadDetailsPage({super.key, required this.enquiry});

  TutorLeadsController get _leads => Get.isRegistered<TutorLeadsController>()
      ? Get.find<TutorLeadsController>()
      : Get.put(TutorLeadsController());

  String get _phone {
    final p = enquiry.studentMobile.trim();
    return p == 'null' ? '' : p;
  }

  /// WhatsApp needs the country code.
  String get _whatsappNumber {
    final digits = _phone.replaceAll(RegExp(r'\D'), '');
    return digits.length == 10 ? '91$digits' : digits;
  }

  @override
  Widget build(BuildContext context) {
    final info = LeadInfo(
      id: enquiry.leadId,
      studentName: enquiry.studentName,
      board: enquiry.boardName,
      course: enquiry.courseName,
      subject: enquiry.subjectName,
      location: enquiry.location,
      state: enquiry.state,
      mode: enquiry.mode,
      price: enquiry.price,
      coins: enquiry.coins,
      remark: enquiry.remark,
    );
    return Scaffold(
      appBar: PageBar(
        'Lead #${enquiry.leadId}',
        onCoinTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const TutorCoinsScreen())),
        actions: [
          IconButton(
              tooltip: 'Share lead',
              onPressed: info.share,
              icon: const Icon(Icons.share_outlined)),
        ],
      ),
      body: LeadDetailsBody(
        info,
        status: 'Connected',
        extra: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.phone_outlined),
              title: Text(_phone.isEmpty ? 'Number not provided' : _phone),
              subtitle: const Text('Student’s phone number'),
              trailing: _phone.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Copy number',
                      icon: const Icon(Icons.copy, size: 20),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: _phone));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Number copied')));
                      },
                    ),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.support_agent),
              title: const Text('Connect with a VIP tutors bureau'),
              subtitle: const Text('Sends our support team an email'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _askForBureau(context),
            ),
            const Divider(),
            const SizedBox(height: 12),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () =>
                  declineLead(context, _leads, enquiry.grabLeadId.toString()),
              child: const Text('Decline lead'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ActionBar(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _phone.isEmpty
                    ? null
                    : () => _launch(
                        'https://wa.me/$_whatsappNumber?text=Hi%2C%20I%20am%20interested%20in%20your%20tuition%20requirement.',
                        context),
                child: const Text('WhatsApp'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _phone.isEmpty
                    ? null
                    : () => _launch('tel:$_phone', context),
                icon: const Icon(Icons.call, size: 20),
                label: const Text('Call'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Asks the support team to connect a VIP bureau for this lead.
  /// (There is no VIP bureau contact in the app data yet.)
  Future<void> _askForBureau(BuildContext context) async {
    final sent = await SupportContact.compose(
      subject: 'VIP Tutors Bureau request – Lead #${enquiry.leadId}',
      body: 'Please connect me with a VIP Tutors Bureau for lead '
          '#${enquiry.leadId} (${Fmt.join([
            enquiry.courseName,
            enquiry.subjectName,
            enquiry.location,
          ])}).',
    );
    if (!sent && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please email ${SupportContact.email}')));
    }
  }

  Future<void> _launch(String url, BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened) {
      messenger.showSnackBar(
          const SnackBar(content: Text('No app found to open this')));
    }
  }
}
