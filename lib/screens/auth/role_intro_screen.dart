import 'package:flutter/material.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

import 'login_screen.dart';
import 'register_screen.dart';

class RoleIntroScreen extends StatelessWidget {
  final String role;
  final int roleId;

  const RoleIntroScreen({super.key, required this.role, required this.roleId});

  static const _points = {
    2: [
      (Icons.near_me_outlined, 'See tuition enquiries near you'),
      (Icons.toll_outlined, 'Use coins to unlock the ones you want'),
      (Icons.menu_book_outlined, 'Notes, past papers and courses'),
    ],
    3: [
      (Icons.person_search_outlined, 'Post what you need and hear from tutors'),
      (Icons.home_work_outlined, 'Learn at home or online'),
      (Icons.menu_book_outlined, 'Notes, past papers and courses'),
    ],
    5: [
      (Icons.post_add_outlined, 'Post and manage your enquiries'),
      (Icons.group_add_outlined, 'Invite your tutors to the app'),
      (Icons.campaign_outlined, 'Share enquiries on social media'),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    void open(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));

    return AuthPage(
      title: Fmt.title(role),
      subtitle: const TextSpan(text: "Here's what you can do in the app."),
      children: [
        for (final (icon, label) in _points[roleId] ?? _points[3]!)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primaryColor),
                const SizedBox(width: 16),
                Expanded(child: Text(label, style: text.bodyLarge)),
              ],
            ),
          ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () => open(RegisterScreen(role: role, roleId: roleId)),
          child: const Text('Create an account'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => open(LoginScreen(role: role, roleId: roleId)),
          child: const Text('Log in'),
        ),
      ],
    );
  }
}
