import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/feedback_student.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/history_student.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/notification_student.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/student_profile_screen.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/support_student.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/transactions_student.dart';
import 'package:urbantutorsapp/screens/student/mycourses_student.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class StudentDrawer extends StatefulWidget {
  const StudentDrawer({super.key});

  @override
  State<StudentDrawer> createState() => _StudentDrawerState();
}

class _StudentDrawerState extends State<StudentDrawer> {
  final ProfileUpdateController _profile =
      Get.isRegistered<ProfileUpdateController>()
          ? Get.find<ProfileUpdateController>()
          : Get.put(ProfileUpdateController());

  @override
  void initState() {
    super.initState();
    if (_profile.studentprofileData.value == null) {
      _profile.fetchProfileForStudent();
    }
  }

  @override
  Widget build(BuildContext context) => Obx(() {
        final p = _profile.studentprofileData.value;
        return AccountDrawer(
          name: pickName([p?.studentName, StorageService.cachedUserName],
              fallback: 'Student'),
          detail: p?.profileId ?? '',
          image: p?.profilePicture,
          onProfile: () => const StudentProfileScreen(),
          entries: [
            MenuEntry(Icons.notifications_outlined, 'Notifications',
                () => const NotificationStudent()),
            MenuEntry(Icons.menu_book_outlined, 'My courses',
                () => const MycoursesStudent()),
            MenuEntry(Icons.receipt_long_outlined, 'Transactions',
                () => const TransactionsStudent()),
            MenuEntry(Icons.history, 'History', () => const HistoryStudent()),
            MenuEntry(Icons.rate_review_outlined, 'Feedback',
                () => const FeedbackStudent()),
            MenuEntry(
                Icons.support_agent, 'Support', () => const SupportStudent()),
          ],
        );
      });
}
