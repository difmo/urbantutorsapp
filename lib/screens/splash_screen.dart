import 'package:flutter/material.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/welcome/welcome_screen.dart';
import 'package:urbantutorsapp/utils/home_router.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;

  final ProfileUpdateController _profileUpdateController =
      Get.put(ProfileUpdateController());
  final MasterDataController _masterDataController =
      Get.put(MasterDataController());
  @override
  void initState() {
    super.initState();
    _masterDataController.fetchMasterData();
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _logoAnimation = CurvedAnimation(
      parent: _logoController,
      curve: Curves.easeOut,
    );

    _logoController.forward();
    _navigateAfterDelay();
  }

  Future<void> _initTeacherProfile() async {
    await _profileUpdateController.fetchProfileForTutor();
    final status =
        _profileUpdateController.tutorprofileData.value?.profileStatus;
    if (status != null) {
      await StorageService.saveIsProfileStatus(status);
    }
  }

  Future<void> _initStudentProfile() async {
    await _profileUpdateController.fetchProfileForStudent();
    final status =
        _profileUpdateController.studentprofileData.value?.profileStatus;
    if (status != null) {
      await StorageService.saveIsProfileStatus(status);
    }
  }

  Future<void> _initAdminProfile() async {
    await _profileUpdateController.fetchProfileForAdmin();
    final status =
        _profileUpdateController.adminProfileData.value?.tutorburoProfileStatus;
    if (status != null) {
      await StorageService.saveIsProfileStatus(status);
    }
  }

  Future<void> _navigateAfterDelay() async {
    try {
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;

      final token = await StorageService.getToken();
      final roleId = await StorageService.getRoleId();
      if (!mounted) return;

      // Refresh the profile status from the server before routing, so a
      // profile approved since the last launch opens the right screen. If the
      // server is slow or unreachable, fall back to the stored status.
      if (token != null &&
          token.trim().isNotEmpty &&
          (roleId == 2 || roleId == 3 || roleId == 5)) {
        final refresh = switch (roleId) {
          3 => _initStudentProfile(),
          2 => _initTeacherProfile(),
          5 => _initAdminProfile(),
          _ => Future<void>.value(),
        };
        try {
          await refresh.timeout(const Duration(seconds: 3));
        } catch (e) {
          debugPrint('Splash profile refresh failed: $e');
        }
        if (!mounted) return;
      }

      final profileStatus = await StorageService.getIsProfileStatus();
      if (!mounted) return;

      final currentToken = await StorageService.getToken();
      if (!mounted) return;
      final Widget dashboard = (currentToken != null &&
              currentToken.trim().isNotEmpty &&
              roleId != null)
          ? homeScreenFor(roleId, profileStatus)
          : const WelcomeScreen();

      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => dashboard));
    } catch (e, st) {
      debugPrint('Error in splash navigation: $e\n$st');
      if (mounted) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const WelcomeScreen()));
      }
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: FadeTransition(
          opacity: _logoAnimation,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppLogo(size: 88),
              const SizedBox(height: 20),
              Text('Urban Tutors', style: text.headlineMedium),
              const SizedBox(height: 32),
              const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, semanticsLabel: 'Loading'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
