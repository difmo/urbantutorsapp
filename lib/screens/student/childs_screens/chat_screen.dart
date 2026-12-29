import 'package:flutter/material.dart';
import 'package:urbantutorsapp/screens/student/search_tutor_screen.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Chat with a tutor.
///
/// The server can send chat messages (/chat_send) but has no endpoint to load
/// a conversation, so real two-way chat isn't possible yet. Until then this
/// screen says so and points students to posting a requirement, instead of
/// showing a made-up conversation whose messages were never delivered.
class ChatScreen extends StatelessWidget {
  final String teacherName;

  const ChatScreen({super.key, this.teacherName = 'Tutor'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PageBar(Fmt.title(teacherName)),
      body: MessageView(
        icon: Icons.forum_outlined,
        title: 'Chat isn’t available yet',
        message: 'Post what you need and matching tutors will contact you.',
        action: 'Find a tutor',
        onAction: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SearchTutorScreen()),
        ),
      ),
    );
  }
}
