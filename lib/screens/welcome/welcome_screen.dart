import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:urbantutorsapp/screens/auth/role_intro_screen.dart';
import 'package:urbantutorsapp/utils/app_log.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late final _terms = TapGestureRecognizer()
    ..onTap = () => openWebsite(
        context, 'https://www.urbantutors.pro/terms-and-conditions');
  late final _privacy = TapGestureRecognizer()
    ..onTap = () =>
        openWebsite(context, 'https://www.urbantutors.pro/privacy-policy');

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  void _choose(String role, int roleId) {
    AppLog.i('Selected Role: $role (ID: $roleId)', name: 'AUTH');
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => RoleIntroScreen(role: role, roleId: roleId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const link =
        TextStyle(color: AppColors.primaryColor, fontWeight: FontWeight.w600);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (_, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PageWidth(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Image.asset('assets/icons/urban.png',
                                width: 64,
                                height: 64,
                                excludeFromSemantics: true),
                          ),
                          const SizedBox(height: 28),
                          Text('Welcome to Urban Tutors',
                              style:
                                  text.headlineMedium!.copyWith(fontSize: 30)),
                          const SizedBox(height: 8),
                          Text('How will you use the app?',
                              style: text.bodyLarge!
                                  .copyWith(color: AppColors.textMuted)),
                          const SizedBox(height: 28),
                          _RoleRow(
                            icon: Icons.school_outlined,
                            title: 'Student or parent',
                            subtitle: 'Find a private tutor, notes and courses',
                            onTap: () => _choose('Student / Parent', 3),
                          ),
                          const SizedBox(height: 12),
                          _RoleRow(
                            icon: Icons.person_outline,
                            title: 'Private tutor',
                            subtitle: 'Find students who need your subjects',
                            onTap: () => _choose('Private Tutor', 2),
                          ),
                          const SizedBox(height: 12),
                          _RoleRow(
                            icon: Icons.apartment_outlined,
                            title: 'Tutors bureau',
                            subtitle: 'Post enquiries and work with tutors',
                            onTap: () => _choose('Tutors Bureau', 5),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                    child: Text.rich(
                      TextSpan(
                        text: 'By continuing, you agree to our ',
                        children: [
                          TextSpan(
                              text: 'Terms', style: link, recognizer: _terms),
                          const TextSpan(text: ' and '),
                          TextSpan(
                              text: 'Privacy Policy',
                              style: link,
                              recognizer: _privacy),
                          const TextSpan(text: '.'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: text.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleRow extends StatelessWidget {
  const _RoleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.fieldBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 12, 18),
          child: Row(
            children: [
              Icon(icon, size: 28, color: AppColors.primaryColor),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text(subtitle, style: text.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}
