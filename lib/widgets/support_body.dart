import 'package:flutter/material.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';
import 'package:urbantutorsapp/utils/support_contact.dart';

/// Support page content shared by all roles: email, common questions and a
/// box to send a query to the support team.
class SupportBody extends StatefulWidget {
  const SupportBody({super.key, required this.faqs});

  /// Question → answer.
  final Map<String, String> faqs;

  static const student = {
    'How do I connect with a private tutor?':
        'Tap Search a Private Tutor on Home and post your requirement. Matching tutors will contact you.',
    'How can I upgrade my plan?':
        'Open Upgrade, choose a coin pack and pay online.',
    'Where can I find courses I bought?':
        'Open the menu and select My Courses.',
    'What payment methods are accepted?':
        'Payments go through Razorpay. The methods available to you are shown at checkout.',
  };

  static const tutor = {
    'How do I connect with a student?':
        'Get a Pro Membership to connect directly, or grab suitable leads using coins.',
    'How do I buy coins?':
        'Tap your coin balance at the top, choose a pack and pay online.',
    'Where can I find courses I bought?':
        'Open the menu and select My Courses.',
    'What payment methods are accepted?':
        'Payments go through Razorpay. The methods available to you are shown at checkout.',
  };

  static const bureau = {
    'How do I add a lead?':
        'Tap Add Lead at the bottom of Home and fill in the details.',
    'How do I invite tutors?':
        'Tap Tutor at the bottom of Home and share the link with them.',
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
    const heading = TextStyle(fontSize: 18, fontWeight: FontWeight.bold);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text("We're here to help!",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          color: AppColors.accentColor.withValues(alpha: .08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.primaryColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading:
                const Icon(Icons.email_outlined, color: AppColors.primaryColor),
            title: const Text('Email us',
                style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text(SupportContact.email),
            trailing: const Icon(Icons.chevron_right),
            onTap: _send,
          ),
        ),
        const SizedBox(height: 28),
        const Text('Frequently asked questions', style: heading),
        const SizedBox(height: 4),
        for (final faq in widget.faqs.entries)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 12),
            expandedAlignment: Alignment.centerLeft,
            title: Text(faq.key, style: const TextStyle(fontSize: 15)),
            children: [
              Text(faq.value, style: const TextStyle(color: Colors.black54)),
            ],
          ),
        const SizedBox(height: 28),
        const Text('Send us your question', style: heading),
        const SizedBox(height: 12),
        TextField(
          controller: _query,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            hintText: 'Type your issue or question here...',
            errorText: _error,
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.send_outlined),
          label: const Text('Send by email'),
        ),
      ],
    );
  }
}
