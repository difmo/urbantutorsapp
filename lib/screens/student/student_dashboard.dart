import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/chat_user_list_screen.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/history_screen.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/support_screen.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/upgrade_screen.dart';
import 'package:urbantutorsapp/screens/student/notes_screen.dart';
import 'package:urbantutorsapp/screens/student/pdf_courses_screen.dart';
import 'package:urbantutorsapp/screens/student/search_tutor_screen.dart';
import 'package:urbantutorsapp/widgets/custom_student_nav_bar.dart';
import 'package:urbantutorsapp/widgets/student_drawer.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/student_profile_screen.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  int _currentIndex = 0;

  /// Every tab but Home.
  final List<Widget> _screens = [
    ChatUserListScreen(),
    Upgradescreen(),
    HistoryScreen(),
    SupportScreen(),
  ];

  late final CoinsController _c;
  late final ProfileUpdateController _p; // ⬅️ NEW
  String _storedUserName = '';

  @override
  void initState() {
    super.initState();
    _c = Get.isRegistered<CoinsController>()
        ? Get.find<CoinsController>()
        : Get.put(CoinsController());
    _c.refreshAll();

    _p = Get.isRegistered<ProfileUpdateController>()
        ? Get.find<ProfileUpdateController>()
        : Get.put(ProfileUpdateController());
    // Try to ensure profile is present
    _p.fetchProfileForStudent();

    StorageService.getUserName().then((n) {
      if (mounted && n != null && n.trim().isNotEmpty) {
        setState(() => _storedUserName = n.trim());
      }
    });
  }

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final prof = _p.studentprofileData.value;
      return Scaffold(
        endDrawer: const StudentDrawer(),
        appBar: AccountBar(
          name: pickName([
            prof?.studentName,
            StorageService.cachedUserName,
            _storedUserName,
          ], fallback: 'Student'),
          image: prof?.profilePicture,
          onProfileTap: () => _open(const StudentProfileScreen()),
          onCoinTap: () => setState(() => _currentIndex = 2),
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: [_home(context), ..._screens],
        ),
        bottomNavigationBar: CustomStudentNavBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
        ),
      );
    });
  }

  Widget _home(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PageWidth(
      child: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Find a private tutor', style: text.headlineSmall),
                  const SizedBox(height: 6),
                  Text(
                    'Tell us the class, subject and area. Tutors who match '
                    'will contact you, for home or online lessons.',
                    style:
                        text.bodyMedium!.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _open(const SearchTutorScreen()),
                    icon: const Icon(Icons.search, size: 20),
                    label: const Text('Find a tutor'),
                  ),
                ],
              ),
            ),
          ),
          const SectionHeading('Study material'),
          LinkRow(
            icon: Icons.description_outlined,
            title: 'Notes',
            subtitle: 'By class, subject and chapter',
            onTap: () => _open(const NotesScreen(flags: "Note")),
          ),
          const Divider(indent: 56),
          LinkRow(
            icon: Icons.quiz_outlined,
            title: 'Previous year questions',
            subtitle: 'Practise with past exam papers',
            onTap: () => _open(const NotesScreen(flags: "pyq")),
          ),
          const Divider(indent: 56),
          LinkRow(
            icon: Icons.picture_as_pdf_outlined,
            title: 'PDF courses',
            subtitle: 'Buy once, read any time',
            onTap: () => _open(const PDFCoursesScreen()),
          ),
          const SectionHeading('More'),
          LinkRow(
            icon: Icons.account_balance_outlined,
            title: 'Admission help',
            subtitle: 'Guidance from Make My Career',
            trailing: const Icon(Icons.open_in_new,
                size: 20, color: AppColors.textFaint),
            onTap: () => openWebsite(context, 'https://makemycareer.in/'),
          ),
          const Divider(indent: 56),
          const LinkRow(
            icon: Icons.extension_outlined,
            title: 'Chess',
            subtitle: 'Brain training for students',
            trailing: StatusBadge('Coming soon'),
            onTap: null,
          ),
        ],
      ),
    );
  }
}
