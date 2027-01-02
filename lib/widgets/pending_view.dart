import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';
import 'package:urbantutorsapp/utils/home_router.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

/// Shown while the team verifies a profile. Opens the dashboard as soon as the
/// server says the profile is approved.
class PendingView extends StatefulWidget {
  const PendingView(
      {super.key, required this.roleId, required this.fetchStatus});
  final int roleId;

  /// Asks the server for the profile status; null if it could not be read.
  final Future<int?> Function() fetchStatus;

  @override
  State<PendingView> createState() => _PendingViewState();
}

class _PendingViewState extends State<PendingView> with WidgetsBindingObserver {
  Timer? _timer;
  bool _busy = false;
  bool _showBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _check());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check({bool byUser = false}) async {
    if (!mounted || _busy) return;
    _busy = true;
    if (byUser) setState(() => _showBusy = true);
    int? status;
    try {
      status = await widget.fetchStatus();
    } catch (_) {
      // Treated as "could not read" below.
    }
    _busy = false;
    if (!mounted) return;
    if (_showBusy) setState(() => _showBusy = false);

    if (status == 0 || status == 2) {
      _timer?.cancel();
      await StorageService.saveIsProfileStatus(status!);
      Get.offAll(() => homeScreenFor(widget.roleId, status));
      Get.snackbar(
        status == 2 ? 'Verified' : 'Profile not complete',
        status == 2
            ? 'Your profile has been verified.'
            : 'Please complete your profile and submit it again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: status == 2 ? Colors.green : Colors.orange.shade800,
        colorText: Colors.white,
      );
    } else if (byUser) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(status == null
            ? 'Could not check. Please try again.'
            : 'Your profile is still under verification.'),
      ));
    }
  }

  Future<void> _logout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can log in again with your mobile number.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Log out')),
        ],
      ),
    );
    if (yes == true) await Session.logout();
  }

  @override
  Widget build(BuildContext context) {
    // Dark clock and battery icons, as the background is light.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                children: [
                  const Icon(Icons.access_time_filled_rounded,
                      size: 80, color: AppColors.primaryColor),
                  const SizedBox(height: 24),
                  const Text(
                    'Your profile is under verification',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textColor),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Our team will verify your account within 24 hours. '
                    'The app opens by itself once you are approved.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textColor.withValues(alpha: 0.7),
                        height: 1.5),
                  ),
                  const SizedBox(height: 36),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _showBusy ? null : () => _check(byUser: true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(_showBusy ? 'Checking…' : 'Refresh Status'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(onPressed: _logout, child: const Text('Log out')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
