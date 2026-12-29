import 'package:flutter/material.dart';
import 'package:urbantutorsapp/screens/shared/notes_browser.dart';

class TutorPyqScreen extends StatelessWidget {
  /// 'pyq' for past papers, otherwise notes.
  final String? flags;
  const TutorPyqScreen({super.key, this.flags = 'pyq'});

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: NotesBrowser(type: flags));
}
