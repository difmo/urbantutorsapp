import 'package:flutter/material.dart';
import 'package:urbantutorsapp/screens/shared/notes_browser.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/coins_student.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class NotesScreen extends StatelessWidget {
  /// 'pyq' for past papers, otherwise notes.
  final String? flags;
  const NotesScreen({super.key, this.flags});

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: PageBar(flags == 'pyq' ? 'Previous year questions' : 'Notes',
          onCoinTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const CoinsStudentScreen()))),
      body: NotesBrowser(type: flags));
}
