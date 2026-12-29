import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';
import 'package:urbantutorsapp/utils/session.dart';

import 'basics.dart';
import 'format.dart';

class MenuEntry {
  const MenuEntry(this.icon, this.label, this.page);
  final IconData icon;
  final String label;
  final Widget Function() page;
}

/// Opens [url] in the browser, or says it couldn't.
Future<void> openWebsite(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened =
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!opened) {
    messenger.showSnackBar(SnackBar(content: Text('Could not open $url')));
  }
}

/// Side menu shared by all roles: the user, their [entries], then the items
/// everyone has.
class AccountDrawer extends StatelessWidget {
  const AccountDrawer({
    super.key,
    required this.name,
    required this.entries,
    this.detail = '',
    this.image,
    this.onProfile,
  });

  final String name;

  /// Phone number or account id.
  final String detail;
  final String? image;
  final List<MenuEntry> entries;
  final Widget Function()? onProfile;

  static const _store =
      'https://play.google.com/store/apps/details?id=pro.urbantutors.app';

  void _open(BuildContext context, Widget Function() page) {
    final nav = Navigator.of(context);
    nav.pop(); // close the menu first
    nav.push(MaterialPageRoute(builder: (_) => page()));
  }

  Future<void> _logout(BuildContext context) async {
    if (await confirmLogout(context)) Session.logout();
  }

  Widget _item(IconData icon, String label, VoidCallback onTap,
          {Color? color}) =>
      ListTile(
        minTileHeight: 50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        leading: Icon(icon, size: 22, color: color ?? AppColors.textMuted),
        title:
            Text(label, style: TextStyle(color: color ?? AppColors.textColor)),
        onTap: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Drawer(
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            InkWell(
              onTap:
                  onProfile == null ? null : () => _open(context, onProfile!),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
                child: Row(
                  children: [
                    AppAvatar(name: name, image: image, size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(Fmt.title(name),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium),
                          if (detail.isNotEmpty)
                            Text(detail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall),
                          if (onProfile != null) ...[
                            const SizedBox(height: 2),
                            Text('View profile',
                                style: text.labelMedium!.copyWith(
                                    fontSize: 13,
                                    color: AppColors.primaryColor)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(),
            const SizedBox(height: 8),
            for (final e in entries)
              _item(e.icon, e.label, () => _open(context, e.page)),
            const Padding(
                padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
            _item(Icons.share_outlined, 'Share app', () {
              Navigator.pop(context);
              SharePlus.instance.share(
                  ShareParams(text: 'Check out the Urban Tutors app: $_store'));
            }),
            _item(Icons.language, 'Visit website',
                () => openWebsite(context, 'https://www.urbantutors.pro/')),
            _item(
                Icons.article_outlined,
                'Terms and conditions',
                () => openWebsite(context,
                    'https://www.urbantutors.pro/terms-and-conditions')),
            _item(
                Icons.privacy_tip_outlined,
                'Privacy policy',
                () => openWebsite(
                    context, 'https://www.urbantutors.pro/privacy-policy')),
            _item(Icons.logout, 'Log out', () => _logout(context),
                color: AppColors.danger),
          ],
        ),
      ),
    );
  }
}

/// Asks before logging out.
Future<bool> confirmLogout(BuildContext context) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Log out?'),
      content: const Text("You'll need an OTP to log in again."),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
        TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out')),
      ],
    ),
  );
  return sure == true;
}
