import 'package:flutter/material.dart';
import 'package:urbantutorsapp/models/lead__model.dart';
import 'package:urbantutorsapp/screens/admin/create_lead_screen.dart';
import 'package:urbantutorsapp/screens/shared/lead_details.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// A lead this bureau posted. No delete endpoint exists on the server yet, so
/// it can only be edited or posted again.
class LeadDetailsScreen extends StatelessWidget {
  final StudentLead enquiry;
  const LeadDetailsScreen({super.key, required this.enquiry});

  Future<void> _edit(BuildContext context, {required bool repost}) async {
    final changed = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            CreateLeadScreen(lead: enquiry, edit: !repost, repost: repost),
      ),
    );
    // Back to the dashboard, which reloads its leads.
    if (changed == true && context.mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final info = LeadInfo(
      id: enquiry.id,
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
      maxTutors: switch (int.tryParse(enquiry.leadCount.trim()) ?? 0) {
        > 0 && final n => n,
        _ => 1,
      },
      date: enquiry.createdAt,
    );
    return Scaffold(
      appBar: PageBar(
        'Lead #${enquiry.id}',
        actions: [
          IconButton(
              tooltip: 'Share lead',
              onPressed: info.share,
              icon: const Icon(Icons.share_outlined)),
        ],
      ),
      body: LeadDetailsBody(
        info,
        status: switch (enquiry.status) {
          2 => 'Grabbed',
          3 => 'Declined',
          _ => null,
        },
        statusTone: enquiry.status == 3 ? Tone.danger : Tone.success,
      ),
      bottomNavigationBar: ActionBar(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _edit(context, repost: true),
                child: const Text('Edit and repost'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _edit(context, repost: false),
                child: const Text('Edit lead'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
