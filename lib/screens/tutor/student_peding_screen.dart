import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/utils/notify.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/student/student_dashboard.dart';
import 'package:urbantutorsapp/screens/shared/pending_view.dart';
import 'package:urbantutorsapp/utils/home_router.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

class StudentPendingScreen extends StatefulWidget {
  const StudentPendingScreen({super.key});

  @override
  State<StudentPendingScreen> createState() => _StudentPendingScreenState();
}

class _StudentPendingScreenState extends State<StudentPendingScreen>
    with WidgetsBindingObserver {
  Timer? _pollTimer;
  bool _isChecking = false;
  late final ProfileUpdateController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = Get.isRegistered<ProfileUpdateController>()
        ? Get.find<ProfileUpdateController>()
        : Get.put(ProfileUpdateController());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _silentCheck();
      // Auto-poll every 3 seconds so as soon as admin verifies on website,
      // it immediately navigates to StudentDashboardScreen!
      _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        _silentCheck();
      });
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _silentCheck();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleStatusRouting(int status,
      {bool showStillPendingMessage = false}) async {
    if (!mounted) return;
    if (status == 2) {
      // Admin verified! Immediately dismiss pending screen & navigate to StudentDashboard
      _pollTimer?.cancel();
      await StorageService.saveIsProfileStatus(2);
      if (!mounted) return;
      notify('Verified', 'Your profile has been verified.');
      Get.offAll(() => StudentDashboardScreen());
    } else if (status == 0) {
      // Profile rejected or incomplete
      _pollTimer?.cancel();
      await StorageService.saveIsProfileStatus(0);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => homeScreenFor(Roles.student, 0)),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your profile needs to be completed again.'),
        ),
      );
    } else {
      // Still status == 1 (under verification)
      if (showStillPendingMessage && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Not verified yet. Please check again later."),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _silentCheck() async {
    if (!mounted || _isChecking) return;
    try {
      await _controller.fetchProfileForStudent();
      final status = _controller.studentprofileData.value?.profileStatus;
      if (status != null && status != 1) {
        await _handleStatusRouting(status);
      }
    } catch (_) {}
  }

  Future<void> _manualRefresh() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    try {
      await _controller.fetchProfileForStudent();
      final status = _controller.studentprofileData.value?.profileStatus;
      if (status != null && status != 1) {
        await _handleStatusRouting(status);
      } else {
        await _handleStatusRouting(1, showStillPendingMessage: true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Check failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        child: PendingView(checking: _isChecking, onCheck: _manualRefresh),
      );
}
