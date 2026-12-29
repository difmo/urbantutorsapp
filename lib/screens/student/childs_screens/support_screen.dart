import 'package:flutter/material.dart';
import 'package:urbantutorsapp/widgets/support_body.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) => const SafeArea(
        child: Scaffold(body: SupportBody(faqs: SupportBody.student)),
      );
}
