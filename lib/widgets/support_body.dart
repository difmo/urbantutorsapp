import 'package:flutter/material.dart';

import 'package:urbantutorsapp/utils/support_contact.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Support page content shared by all roles: email, common questions and a
/// box to send a query to the support team.
class SupportBody extends StatefulWidget {
  const SupportBody({super.key, required this.faqs});

  /// Question → answer.
  final Map<String, String> faqs;

  static const student = {
    'How do I connect with a private tutor?':
        'Tap Find a tutor on Home and post your requirement. Matching tutors will contact you.',
    'How do I buy coins?': 'Open Coins, choose a pack and pay online.',
    'Where can I find courses I bought?':
        'Open the menu and select My courses.',
    'What payment methods are accepted?':
        'Payments go through Razorpay. The methods available to you are shown at checkout.',
  };

  static const tutor = {
    'How do I connect with a student?':
        'Get a Pro Membership to connect directly, or grab suitable leads using coins.',
    'How do I buy coins?':
        'Tap your coin balance at the top, choose a pack and pay online.',
    'Where can I find courses I bought?':
        'Open the menu and select My courses.',
    'What payment methods are accepted?':
        'Payments go through Razorpay. The methods available to you are shown at checkout.',
  };

  static const bureau = {
    'How do I add a lead?':
        'Tap Add lead at the bottom of Home and fill in the details.',
    'How do I invite tutors?':
        'Tap Add tutor at the bottom of Home and share the link with them.',
    'How do I buy coins?':
        'Tap your coin balance at the top, choose a pack and pay online.',
    'What payment methods are accepted?':
        'Payments go through Razorpay. The methods available to you are shown at checkout.',
  };

  @override
  State<SupportBody> createState() => _SupportBodyState();
}

class _SupportBodyState extends State<SupportBody> {
  final _query = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _send({String body = ''}) async {
    final opened =
        await SupportContact.compose(subject: 'Support request', body: body);
    if (!mounted || opened) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content:
          Text('No email app found. Please write to ${SupportContact.email}.'),
    ));
  }

  void _submit() {
    final text = _query.text.trim();
    setState(() => _error = text.isEmpty ? 'Please type your question' : null);
    if (text.isEmpty) return;
    FocusScope.of(context).unfocus();
    _send(body: text);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PageWidth(
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.only(top: 4, bottom: 32),
        children: [
          const SectionHeading('Common questions',
              padding: EdgeInsets.fromLTRB(16, 16, 16, 4)),
          for (final faq in widget.faqs.entries) ...[
            ExpansionTile(
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedAlignment: Alignment.centerLeft,
              title: Text(faq.key),
              children: [
                Text(faq.value,
                    style:
                        text.bodyMedium!.copyWith(color: AppColors.textMuted)),
              ],
            ),
            const Divider(indent: 16),
          ],
          const SectionHeading('Still need help?'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _query,
                  minLines: 4,
                  maxLines: 8,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: InputDecoration(
                    hintText: 'Describe the problem or question',
                    errorText: _error,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                    onPressed: _submit, child: const Text('Send by email')),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text(SupportContact.email),
            subtitle: const Text('Write to us directly'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _send,
          ),
        ],
      ),
    );
  }
}
