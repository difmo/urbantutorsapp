import 'package:flutter/material.dart';
import 'package:urbantutorsapp/widgets/support_body.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class SupportStudent extends StatelessWidget {
  const SupportStudent({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
      appBar: PageBar('Support'),
      body: SafeArea(child: SupportBody(faqs: SupportBody.student)));
}
