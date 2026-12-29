import 'package:flutter/material.dart';
import 'package:urbantutorsapp/widgets/student_history_view.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class HistoryStudent extends StatelessWidget {
  const HistoryStudent({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(appBar: PageBar('History'), body: StudentHistoryView());
}
