import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/shared/pending_view.dart';
import 'package:urbantutorsapp/utils/home_router.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

class AdminPendingScreen extends StatefulWidget {
  const AdminPendingScreen({super.key});

  @override
  State<AdminPendingScreen> createState() => _AdminPendingScreenState();
}

class _AdminPendingScreenState extends State<AdminPendingScreen> {
  bool _checking = false;

  Future<void> _check() async {
    setState(() => _checking = true);
    try {
      await _refreshProfile(context);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _refreshProfile(BuildContext context) async {
    final controller = Get.find<ProfileUpdateController>();
    await controller.fetchProfileForAdmin();
    final status = controller.adminProfileData.value?.tutorburoProfileStatus;
    if (status != null && status != 1) {
      // Approved (2) → dashboard; sent back / not submitted (0) → form.
      await StorageService.saveIsProfileStatus(status);
      if (!context.mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => homeScreenFor(Roles.tutorBureau, status)),
      );
      if (status == 0) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Your profile was not submitted. Please complete it again.'),
        ));
      }
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Not verified yet. Please check again later."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      PendingView(checking: _checking, onCheck: _check);
}
