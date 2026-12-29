import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/admin/admin_profile_screen.dart';
import 'package:urbantutorsapp/screens/admin/admin_support_screen.dart';
import 'package:urbantutorsapp/screens/admin/feedback_admin.dart';
import 'package:urbantutorsapp/screens/admin/history_admin.dart';
import 'package:urbantutorsapp/screens/admin/notification_admin.dart';
import 'package:urbantutorsapp/screens/admin/transaction_admin.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class Admindrawer extends StatefulWidget {
  const Admindrawer({super.key});

  @override
  State<Admindrawer> createState() => _AdmindrawerState();
}

class _AdmindrawerState extends State<Admindrawer> {
  final ProfileUpdateController _profile =
      Get.isRegistered<ProfileUpdateController>()
          ? Get.find<ProfileUpdateController>()
          : Get.put(ProfileUpdateController());

  @override
  void initState() {
    super.initState();
    if (_profile.adminProfileData.value == null) {
      _profile.fetchProfileForAdmin();
    }
  }

  @override
  Widget build(BuildContext context) => Obx(() {
        final p = _profile.adminProfileData.value;
        return AccountDrawer(
          name: pickName([p?.tutorburoName, StorageService.cachedUserName],
              fallback: 'Bureau'),
          detail: '${p?.tutorburoProfileId ?? ''}',
          image: p?.profilePicture,
          onProfile: () => const AdminProfileScreen(),
          entries: [
            MenuEntry(Icons.notifications_outlined, 'Notifications',
                () => const NotificationAdmin()),
            MenuEntry(Icons.receipt_long_outlined, 'Transactions',
                () => const TransactionAdmin()),
            MenuEntry(Icons.history, 'Reports', () => const HistoryAdmin()),
            MenuEntry(Icons.rate_review_outlined, 'Feedback',
                () => const FeedbackAdmin()),
            MenuEntry(Icons.support_agent, 'Support',
                () => const AdminSupportScreen()),
          ],
        );
      });
}
