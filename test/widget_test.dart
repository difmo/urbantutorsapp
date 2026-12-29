import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:urbantutorsapp/screens/welcome/welcome_screen.dart';
import 'package:urbantutorsapp/widgets/custom_student_nav_bar.dart';
import 'package:urbantutorsapp/widgets/custom_teacher_nav_bar.dart';

void main() {
  testWidgets('WelcomeScreen shows the three role buttons', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Urban Tutors'), findsOneWidget);
    expect(find.text('Student or parent'), findsOneWidget);
    expect(find.text('Private tutor'), findsOneWidget);
    expect(find.text('Tutors bureau'), findsOneWidget);
  });

  testWidgets('CustomStudentNavBar renders items and reports taps',
      (tester) async {
    int? tapped;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        bottomNavigationBar: CustomStudentNavBar(
          currentIndex: 0,
          onTap: (i) => tapped = i,
        ),
      ),
    ));

    for (final label in ['Home', 'Tutors', 'Coins', 'History', 'Support']) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Coins'));
    expect(tapped, 2);
  });

  testWidgets('CustomTeacherNavBar renders items and reports taps',
      (tester) async {
    int? tapped;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        bottomNavigationBar: CustomTeacherNavBar(
          currentIndex: 0,
          onTap: (i) => tapped = i,
        ),
      ),
    ));

    for (final label in [
      'Home',
      'Notes',
      'PYQs',
      'Courses',
      'Students',
      'Support'
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Support'));
    expect(tapped, 5);
  });
}
