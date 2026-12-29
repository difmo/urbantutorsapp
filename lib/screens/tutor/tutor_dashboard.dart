import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/controllers/tutor_leads_controller.dart';
import 'package:urbantutorsapp/models/profile_modals/tutor_response_modal.dart';

import 'package:urbantutorsapp/screens/tutor/dashboard_home_tab.dart';
import 'package:urbantutorsapp/screens/tutor/notes_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_chat_screen.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_coins_screen.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_courses_screen.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_pyq_screen.dart';
import 'package:urbantutorsapp/screens/tutor/support_tutor.dart';

import 'package:urbantutorsapp/screens/tutor/tutor_profile.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/widgets/custom_teacher_nav_bar.dart';
import 'package:urbantutorsapp/widgets/tutor_drawer.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class TutorDashboard extends StatefulWidget {
  const TutorDashboard({super.key});

  @override
  State<TutorDashboard> createState() => _TutorDashboardState();
}

class _TutorDashboardState extends State<TutorDashboard> {
  // Controllers
  late final CoinsController _coins;
  late final ProfileUpdateController _p;
  late final Worker _nameWorker;
  String _storedUserName = '';

  // Bottom nav
  int _currentIndex = 0;
  final List<Widget> _screens = [
    DashboardHomeTab(),
    NotesTutor(),
    TutorPyqScreen(),
    TutorCoursesScreen(),
    TutorChatScreen(),
    SupportTutor(),
  ];

  @override
  void initState() {
    super.initState();

    Get.put(TutorLeadsController());

    _loadUserName();

    _coins = Get.isRegistered<CoinsController>()
        ? Get.find<CoinsController>()
        : Get.put(CoinsController());
    _coins.refreshAll();

    _p = Get.isRegistered<ProfileUpdateController>()
        ? Get.find<ProfileUpdateController>()
        : Get.put(ProfileUpdateController());
    _p.fetchProfileForTutor();

    _nameWorker = ever(_p.tutorprofileData, (prof) {
      if (prof == null) return;
      final serverName = prof.teacherName?.trim() ?? '';
      bool isGeneric(String s) =>
          s.isEmpty ||
          s.toLowerCase() == 'user' ||
          s.toLowerCase() == 'tutor' ||
          s.toLowerCase() == 'urban user';

      if (!isGeneric(serverName)) {
        StorageService.saveUserName(serverName);
        if (mounted && _storedUserName != serverName) {
          setState(() => _storedUserName = serverName);
        }
      }
    });
  }

  Future<void> _loadUserName() async {
    try {
      final name = await StorageService.getUserName();
      if (name != null &&
          name.trim().isNotEmpty &&
          name.trim().toLowerCase() != 'user' &&
          name.trim().toLowerCase() != 'urban user' &&
          name.trim().toLowerCase() != 'tutor') {
        if (mounted) setState(() => _storedUserName = name.trim());
        final prof = _p.tutorprofileData.value;
        if (prof != null) {
          final tName = prof.teacherName?.trim() ?? '';
          if (tName.isEmpty ||
              tName.toLowerCase() == 'user' ||
              tName.toLowerCase() == 'tutor') {
            final json = prof.toJson();
            json['teacher_name'] = name.trim();
            _p.tutorprofileData.value = TutorProfileData.fromJson(json);
          }
        }
        return;
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameWorker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void open(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));

    return Obx(() {
      final prof = _p.tutorprofileData.value;
      return Scaffold(
        endDrawer: const Tutordrawer(),
        appBar: AccountBar(
          name: pickName([
            prof?.teacherName,
            _storedUserName,
            StorageService.cachedUserName,
          ], fallback: 'Tutor'),
          image: prof?.profilePicture,
          onProfileTap: () => open(const TutorProfile()),
          onCoinTap: () => open(const TutorCoinsScreen()),
        ),
        body: _screens[_currentIndex],
        bottomNavigationBar: CustomTeacherNavBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
        ),
      );
    });
  }
}
