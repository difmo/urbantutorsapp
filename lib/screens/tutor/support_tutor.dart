import 'package:flutter/material.dart';
import 'package:urbantutorsapp/widgets/support_body.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class SupportTutor extends StatelessWidget {
  const SupportTutor({super.key, this.showAppBar = false});

  /// True when opened as its own page rather than as a dashboard tab.
  final bool showAppBar;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: showAppBar ? const PageBar('Support') : null,
        body: const SafeArea(child: SupportBody(faqs: SupportBody.tutor)),
      );
}
