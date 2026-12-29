import 'package:flutter/material.dart';
import 'package:urbantutorsapp/screens/shared/courses.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/coins_student.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class PDFCoursesScreen extends StatelessWidget {
  const PDFCoursesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: PageBar('PDF courses',
          onCoinTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const CoinsStudentScreen()))),
      body: const CourseStoreView());
}
