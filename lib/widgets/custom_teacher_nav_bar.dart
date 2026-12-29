import 'package:flutter/material.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class CustomTeacherNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomTeacherNavBar({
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
          NavItem(Icons.description_outlined, Icons.description, 'Notes'),
          NavItem(Icons.quiz_outlined, Icons.quiz, 'PYQs'),
          NavItem(Icons.menu_book_outlined, Icons.menu_book, 'Courses'),
          NavItem(Icons.people_outline, Icons.people, 'Students'),
          NavItem(Icons.help_outline, Icons.help, 'Support'),
        ],
      );
}
