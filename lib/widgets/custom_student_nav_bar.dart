import 'package:flutter/material.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class CustomStudentNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomStudentNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => AppNavBar(
        index: currentIndex,
        onTap: onTap,
        items: const [
          NavItem(Icons.home_outlined, Icons.home, 'Home'),
          NavItem(Icons.people_outline, Icons.people, 'Tutors'),
          NavItem(Icons.toll_outlined, Icons.toll, 'Coins'),
          NavItem(Icons.history, Icons.history, 'History'),
          NavItem(Icons.help_outline, Icons.help, 'Support'),
        ],
      );
}
