import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/tutor/feedback_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/get_pro_membership.dart';
import 'package:urbantutorsapp/screens/tutor/mycourses_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/notification_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/review_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/support_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/transactions_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_profile.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class Tutordrawer extends StatefulWidget {
  const Tutordrawer({super.key});

  @override
  State<Tutordrawer> createState() => _TutordrawerState();
}

class _TutordrawerState extends State<Tutordrawer> {
  final ProfileUpdateController _profile =
      Get.isRegistered<ProfileUpdateController>()
          ? Get.find<ProfileUpdateController>()
          : Get.put(ProfileUpdateController());

  @override
  void initState() {
    super.initState();
    if (_profile.tutorprofileData.value == null) {
      _profile.fetchProfileForTutor();
    }
  }

  @override
  Widget build(BuildContext context) => Obx(() {
        final p = _profile.tutorprofileData.value;
        return AccountDrawer(
          name: pickName([p?.teacherName, StorageService.cachedUserName],
              fallback: 'Tutor'),
          detail: p?.profileId ?? '',
          image: p?.profilePicture,
          onProfile: () => const TutorProfile(),
          entries: [
            MenuEntry(Icons.workspace_premium_outlined, 'Pro membership',
                () => const GetProMembership()),
            MenuEntry(Icons.notifications_outlined, 'Notifications',
                () => const NotificationTutor()),
            MenuEntry(Icons.menu_book_outlined, 'My courses',
                () => const MycoursesTutor()),
            MenuEntry(Icons.receipt_long_outlined, 'Transactions',
                () => const TransactionsTutor()),
            MenuEntry(Icons.star_outline, 'Write a review',
                () => const ReviewTutor()),
            MenuEntry(Icons.rate_review_outlined, 'Feedback',
                () => const FeedbackTutor()),
            MenuEntry(Icons.support_agent, 'Support',
                () => const SupportTutor(showAppBar: true)),
          ],
        );
      });
}
