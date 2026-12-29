import 'package:flutter/material.dart';
import 'package:urbantutorsapp/utils/support_contact.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Writes feedback and hands it to the user's email app. For every role.
class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key});

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _details = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final sent = await SupportContact.compose(
      subject: 'Feedback: ${_title.text.trim()}',
      body: _details.text.trim(),
    );
    if (!mounted) return;
    if (sent) {
      _title.clear();
      _details.clear();
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(sent
          ? 'Your email app is open. Tap Send to deliver your feedback.'
          : 'No email app found. Please write to ${SupportContact.email}.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const PageBar('Feedback'),
      body: PageWidth(
        child: Form(
          key: _formKey,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              Text(
                'Tell us what works, what doesn’t, or what you’d like to see.',
                style: text.bodyLarge!.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                maxLength: 100,
                decoration: const InputDecoration(
                    labelText: 'Subject', counterText: ''),
                validator: (v) => (v ?? '').trim().length < 3
                    ? 'Please enter a short subject'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _details,
                textCapitalization: TextCapitalization.sentences,
                minLines: 6,
                maxLines: 12,
                maxLength: 999,
                decoration: const InputDecoration(
                    labelText: 'Your feedback', alignLabelWithHint: true),
                validator: (v) => (v ?? '').trim().length < 10
                    ? 'Please add a bit more detail'
                    : null,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                  onPressed: _submit, child: const Text('Continue in email')),
            ],
          ),
        ),
      ),
    );
  }
}
