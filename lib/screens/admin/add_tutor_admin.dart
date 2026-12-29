import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class AddTutorAdmin extends StatelessWidget {
  const AddTutorAdmin({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const PageBar('Add tutor'),
        body: MessageView(
          icon: Icons.group_add_outlined,
          title: 'Invite your tutors',
          message:
              'Send them the app link so they can join and see your leads.',
          action: 'Share app link',
          actionIcon: Icons.share_outlined,
          onAction: () => SharePlus.instance.share(ShareParams(
              text:
                  'Check out Urban Tutors App: https://play.google.com/store/apps/details?id=pro.urbantutors.app&pcampaignid=web_share')),
        ),
      );
}
