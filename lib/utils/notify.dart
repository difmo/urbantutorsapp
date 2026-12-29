import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';

/// Shows a short message at the bottom of the screen. Titles that only say how
/// it went ("Error", "Success") become an icon instead of an extra line.
void notify(String title, String message) {
  const bad = {'error', 'failed', 'timeout', 'notice', 'validation'};
  final kind = title.trim().toLowerCase();
  final failed = bad.contains(kind);
  final plain = failed || kind == 'success';
  Get.rawSnackbar(
    title: plain ? null : title,
    message: message.replaceFirst(RegExp(r'^Exception:\s*'), ''),
    icon: plain
        ? Icon(failed ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white, size: 22)
        : null,
    backgroundColor: AppColors.textColor,
    borderRadius: AppRadius.control,
    margin: const EdgeInsets.all(12),
    maxWidth: AppSpace.maxWidth,
    snackPosition: SnackPosition.BOTTOM,
    duration: Duration(seconds: failed ? 4 : 3),
  );
}
