import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:urbantutorsapp/controllers/lead_controller.dart';
import 'package:urbantutorsapp/models/lead__model.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class PromotAdmin extends StatefulWidget {
  const PromotAdmin({super.key});

  @override
  State<PromotAdmin> createState() => _PromotAdminState();
}

class _PromotAdminState extends State<PromotAdmin> {
  final LeadController leadController = Get.put(LeadController());

  static const _playStoreUrl =
      'https://play.google.com/store/apps/details?id=pro.urbantutors.app';

  /// What a tutor needs to know to pick the lead up in the app.
  static String _message(StudentLead lead) => [
        'New tuition lead #${lead.id}',
        Fmt.join([lead.subjectName, lead.courseName, lead.mode]),
        Fmt.place(lead.location, lead.state),
        '\nGet the app: $_playStoreUrl',
      ].where((l) => l.isNotEmpty).join('\n');

  /// Facebook Share
  void _shareToFacebook(StudentLead lead) {
    // The app has no public lead pages, so share the Play Store listing.
    final url =
        "https://www.facebook.com/sharer/sharer.php?u=${Uri.encodeComponent(_playStoreUrl)}";
    SharePlus.instance
        .share(ShareParams(text: url, subject: "Check this Lead on Facebook!"));
  }

  /// Instagram Share
  void _shareToInstagram(StudentLead lead) {
    final text = _message(lead);
    SharePlus.instance.share(
        ShareParams(text: text, subject: "Check this Lead on Instagram!"));
  }

  /// WhatsApp Share
  void _shareToWhatsApp(StudentLead lead) {
    final text = _message(lead);
    // Open WhatsApp with the message ready; fall back to the share sheet.
    final uri = Uri.parse("https://wa.me/?text=${Uri.encodeComponent(text)}");
    launchUrl(uri, mode: LaunchMode.externalApplication).then((opened) {
      if (!opened) {
        SharePlus.instance
            .share(ShareParams(text: text, subject: "Share Lead on WhatsApp"));
      }
    }).catchError((_) {
      SharePlus.instance
          .share(ShareParams(text: text, subject: "Share Lead on WhatsApp"));
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => leadController.fetchLeads());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageBar('Promote'),
      body: PageWidth(
        child: Obx(() {
          final leads = leadController.studentLeads;
          if (leadController.isLoading.value && leads.isEmpty) {
            return const LoadingList();
          }
          return RefreshIndicator(
            onRefresh: leadController.fetchLeads,
            child: leads.isEmpty
                ? const MessageView(
                    icon: Icons.campaign_outlined,
                    title: 'Nothing to promote yet',
                    message: 'Post a lead first, then share it here.',
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: leads.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (_, i) => _row(leads[i]),
                  ),
          );
        }),
      ),
    );
  }

  Widget _row(StudentLead lead) {
    final text = Theme.of(context).textTheme;
    final title = Fmt.join([lead.subjectName, lead.courseName]);
    Widget share(FaIconData icon, String name, VoidCallback onTap) =>
        IconButton(
          tooltip: 'Share on $name',
          onPressed: onTap,
          icon: FaIcon(icon, size: 22, color: AppColors.textMuted),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title.isEmpty ? 'Lead #${lead.id}' : title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('#${lead.id}', style: text.bodySmall),
                    lead.shareStatus == 0
                        ? const StatusBadge('Not shared')
                        : const StatusBadge('Shared', tone: Tone.success),
                  ],
                ),
              ],
            ),
          ),
          share(FontAwesomeIcons.whatsapp, 'WhatsApp',
              () => _shareToWhatsApp(lead)),
          share(FontAwesomeIcons.facebook, 'Facebook',
              () => _shareToFacebook(lead)),
          share(FontAwesomeIcons.instagram, 'Instagram',
              () => _shareToInstagram(lead)),
        ],
      ),
    );
  }
}
