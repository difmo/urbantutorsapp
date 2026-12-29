import 'package:flutter/material.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Shown while the team checks a new profile. For every role.
class PendingView extends StatelessWidget {
  const PendingView({super.key, required this.checking, required this.onCheck});

  final bool checking;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget step(IconData icon, Color color, String title, String detail) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleMedium),
                    Text(detail, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('We’re checking your profile',
                      style: text.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    'This usually takes up to 24 hours. The app opens as soon '
                    'as you’re verified.',
                    style: text.bodyLarge!.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 32),
                  step(Icons.check_circle, AppColors.success,
                      'Profile submitted', 'We have your details'),
                  step(Icons.timelapse, AppColors.primaryColor,
                      'Being verified', 'Our team is reviewing them'),
                  step(Icons.radio_button_unchecked, AppColors.textFaint,
                      'Ready to use', 'You get full access'),
                  const SizedBox(height: 12),
                  SubmitButton('Check status',
                      onPressed: onCheck, busy: checking),
                  const SizedBox(height: 8),
                  TextButton(
                      onPressed: () async {
                        if (await confirmLogout(context)) Session.logout();
                      },
                      child: const Text('Log out')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
