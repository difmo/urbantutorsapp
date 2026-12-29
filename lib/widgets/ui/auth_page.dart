import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';

import 'account_drawer.dart' show openWebsite;

/// Layout of the sign-in pages: a heading, what to do, then the form.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final InlineSpan subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(shape: const Border()),
      body: SafeArea(
        child: Center(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                        header: true,
                        child: Text(title, style: text.headlineMedium)),
                    const SizedBox(height: 8),
                    Text.rich(subtitle,
                        style: text.bodyLarge!
                            .copyWith(color: AppColors.textMuted)),
                    const SizedBox(height: 28),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "I agree to the Terms & Conditions" with a tappable link. Shows [error]
/// when the user tries to go on without agreeing.
class TermsCheckbox extends StatefulWidget {
  const TermsCheckbox(
      {super.key,
      required this.value,
      required this.onChanged,
      this.error = false});

  final bool value;
  final ValueChanged<bool> onChanged;
  final bool error;

  @override
  State<TermsCheckbox> createState() => _TermsCheckboxState();
}

class _TermsCheckboxState extends State<TermsCheckbox> {
  late final _link = TapGestureRecognizer()
    ..onTap = () => openWebsite(
        context, 'https://www.urbantutors.pro/terms-and-conditions');

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodyMedium!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => widget.onChanged(!widget.value),
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              Checkbox(
                value: widget.value,
                isError: widget.error,
                onChanged: (v) => widget.onChanged(v ?? false),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: 'I agree to the ',
                    children: [
                      TextSpan(
                        text: 'Terms & Conditions',
                        recognizer: _link,
                        style: const TextStyle(
                            color: AppColors.primaryColor,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  style: text,
                ),
              ),
            ],
          ),
        ),
        if (widget.error)
          Padding(
            padding: const EdgeInsets.only(left: 14, top: 2),
            child: Text('Please agree to the Terms & Conditions to continue',
                style: text.copyWith(fontSize: 12, color: AppColors.danger)),
          ),
      ],
    );
  }
}

/// Main button of a form; shows progress while [busy].
class SubmitButton extends StatelessWidget {
  const SubmitButton(this.label,
      {super.key, required this.onPressed, this.busy = false});

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => ElevatedButton(
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, semanticsLabel: 'Please wait'))
            : Text(label),
      );
}
