import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:urbantutorsapp/controllers/tutor_leads_controller.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// What the three lead pages show and share, whatever model it came from.
class LeadInfo {
  const LeadInfo({
    required this.id,
    required this.studentName,
    required this.board,
    required this.course,
    required this.subject,
    required this.location,
    required this.state,
    required this.mode,
    required this.price,
    required this.coins,
    required this.remark,
    this.maxTutors,
    this.date,
  });

  final int id;
  final String studentName;
  final String board;
  final String course;
  final String subject;
  final String location;
  final String state;
  final String mode;
  final String price;
  final String coins;
  final String remark;
  final int? maxTutors;
  final DateTime? date;

  String get place => Fmt.place(location, state);

  void share() {
    String line(String label, String v) =>
        v.trim().isEmpty || v.trim() == 'null' ? '' : '$label: ${v.trim()}\n';
    SharePlus.instance.share(ShareParams(
      subject: 'Tuition Lead #$id',
      text: 'Tuition Lead #$id\n'
          '${line('Posted', Fmt.dateTime(date))}\n'
          '${line('Board', board)}'
          '${line('Class', course)}'
          '${line('Subject', subject)}'
          '${line('Location', place)}'
          '${line('Mode', mode)}'
          '${line('Fee', '${Fmt.rupees(price)}/hr')}'
          '${line('Note', remark)}'
          '${line('Coins needed', coins)}'
          '${line('Max tutors', maxTutors?.toString() ?? '')}\n'
          'Apply on the Urban Tutors app:\n'
          'https://play.google.com/store/apps/details?id=pro.urbantutors.app',
    ));
  }
}

/// Body of the lead pages: the headline, the facts, the note, then [extra].
class LeadDetailsBody extends StatelessWidget {
  const LeadDetailsBody(this.lead,
      {super.key, this.status, this.statusTone = Tone.success, this.extra});

  final LeadInfo lead;
  final String? status;
  final Tone statusTone;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium!.copyWith(color: AppColors.textMuted);
    String clean(String v) => v.trim() == 'null' ? '' : v.trim();
    final title = Fmt.join([lead.subject, lead.course]);
    return PageWidth(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          if (status != null) ...[
            Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge(status!, tone: statusTone)),
            const SizedBox(height: 10),
          ],
          Text(title.isEmpty ? 'Lead #${lead.id}' : title,
              style: text.headlineSmall),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              text: Fmt.rupees(lead.price),
              children: [TextSpan(text: ' per hour', style: muted)],
            ),
            style: text.titleLarge,
          ),
          if (lead.date != null) ...[
            const SizedBox(height: 4),
            Text('Posted ${Fmt.dateTime(lead.date)}', style: text.bodySmall),
          ],
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 6),
          DetailRow('Student', Fmt.title(clean(lead.studentName))),
          DetailRow('Board', clean(lead.board)),
          DetailRow('Class', clean(lead.course)),
          DetailRow('Subject', clean(lead.subject)),
          DetailRow('Mode', clean(lead.mode)),
          DetailRow('Location', lead.place),
          if (lead.maxTutors != null)
            DetailRow(
                'Open to',
                lead.maxTutors == 1
                    ? '1 tutor'
                    : 'Up to ${lead.maxTutors} tutors'),
          DetailRow('Cost to connect',
              clean(lead.coins).isEmpty ? '' : '${clean(lead.coins)} coins',
              valueColor: AppColors.coin),
          if (clean(lead.remark).isNotEmpty) ...[
            const SizedBox(height: 6),
            const Divider(),
            const SizedBox(height: 16),
            Text('Note', style: text.titleMedium),
            const SizedBox(height: 6),
            Text(clean(lead.remark), style: text.bodyMedium),
          ],
          if (extra != null) ...[const SizedBox(height: 24), extra!],
        ],
      ),
    );
  }
}

/// Asks for an optional reason, declines the lead and leaves the page.
Future<void> declineLead(
    BuildContext context, TutorLeadsController leads, String grabLeadId) async {
  final remark = await showDialog<String>(
    context: context,
    builder: (_) => const _DeclineDialog(),
  );
  if (remark == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await leads.declineLead(
        grabLeadId: grabLeadId,
        remark: remark.isEmpty ? 'Lead declined' : remark);
    messenger.showSnackBar(const SnackBar(content: Text('Lead declined')));
    if (context.mounted) Navigator.pop(context);
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Could not decline: $e')));
  }
}

class _DeclineDialog extends StatefulWidget {
  const _DeclineDialog();

  @override
  State<_DeclineDialog> createState() => _DeclineDialogState();
}

class _DeclineDialogState extends State<_DeclineDialog> {
  final _remark = TextEditingController();

  @override
  void dispose() {
    _remark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Decline this lead?'),
        content: TextField(
          controller: _remark,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Reason (optional)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(context, _remark.text.trim()),
              child: const Text('Decline')),
        ],
      );
}
