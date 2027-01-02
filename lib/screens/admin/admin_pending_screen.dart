import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/utils/home_router.dart';
import 'package:urbantutorsapp/widgets/pending_view.dart';

class AdminPendingScreen extends StatelessWidget {
  const AdminPendingScreen({super.key});

  @override
  Widget build(BuildContext context) => PendingView(
        roleId: Roles.tutorBureau,
        fetchStatus: () async {
          final p = Get.isRegistered<ProfileUpdateController>()
              ? Get.find<ProfileUpdateController>()
              : Get.put(ProfileUpdateController());
          await p.fetchProfileForAdmin();
          return p.adminProfileData.value?.tutorburoProfileStatus;
        },
      );
}
