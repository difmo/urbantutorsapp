import 'package:flutter/material.dart';
import 'package:urbantutorsapp/screens/shared/notes_browser.dart';

class NotesTutor extends StatelessWidget {
  /// 'pyq' for past papers, otherwise notes.
  final String? flags;
  const NotesTutor({super.key, this.flags});

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: NotesBrowser(type: flags));
}
