import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:urbantutorsapp/controllers/auth_controller.dart';
import 'package:urbantutorsapp/models/user_new_modal.dart';

import 'package:urbantutorsapp/utils/home_router.dart';
import 'package:urbantutorsapp/utils/session.dart';
import 'package:urbantutorsapp/services/push_token_service.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';
import 'new_user_sheet.dart';

class OTPScreen extends StatefulWidget {
  final String phone;
  final String role;
  final int roleId;
  final String otp;
  final String name;

  const OTPScreen({
    super.key,
    required this.phone,
    required this.role,
    required this.roleId,
    required this.otp,
    required this.name,
  });

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen> {
  String otp = '';
  bool isResending = false;
  bool isVerifying = false;

  /// Empty when logging in; filled in if the number turns out to be new.
  /// Never taken from storage: that may be a previous user's name.
  late String _name = widget.name.trim();
  final TextEditingController _otpController = TextEditingController();
  final AuthController auth = Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    // Do not auto-fill OTP: user must enter OTP manually
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _verifyOtp() async {
    if (isVerifying || otp.length < 6) return;
    FocusScope.of(context).unfocus();
    setState(() => isVerifying = true);
    try {
      final firebaseToken = await PushTokenService.getToken();
      Future<LoginResponse> verify() => auth.verifyOtp(widget.phone, otp.trim(),
          _name, widget.roleId.toString(), firebaseToken);

      LoginResponse loginResponse = await verify();
      if (!mounted) return;

      if (loginResponse.needsName) {
        final choice = await showNewUserSheet(context,
            phone: widget.phone, role: widget.role);
        if (!mounted || choice == null) return;
        final name = choice.name;
        if (name == null) {
          Navigator.pop(context); // back to the number
          return;
        }
        _name = name;
        loginResponse = await verify();
        if (!mounted) return;
        if (!loginResponse.success && !loginResponse.connectionFailed) {
          // The first attempt may have used up the code, so send a fresh one.
          await _sendNewCode(
              'Almost done! Enter the new code we just sent to finish creating '
              'your account.');
          return;
        }
      }

      // Check if the response is successful and data is not null
      if (loginResponse.success && loginResponse.data != null) {
        unawaited(PushTokenService.requestPermission());
        final userData = loginResponse.data!.userData;
        final roleId = (userData?.roles.isNotEmpty == true)
            ? userData!.roles[0].roleId
            : widget.roleId;
        final profileStatus = userData?.profileStatus ?? 0;
        await StorageService.saveIsProfileStatus(profileStatus);

        final dashboard = homeScreenFor(roleId, profileStatus);

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => dashboard),
          (route) => false,
        );

        // Save userData and reset controllers in background
        SharedPreferences.getInstance().then((prefs) {
          prefs.setString("userData", jsonEncode(loginResponse.data!.toJson()));
        });
        Session.resetControllers();
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              loginResponse.message.isNotEmpty
                  ? loginResponse.message
                  : 'Invalid OTP. Please check and try again.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Verification error: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => isVerifying = false);
    }
  }

  Future<void> _resendCode() => _sendNewCode('OTP resent');

  Future<void> _sendNewCode(String message) async {
    if (isResending) return;
    setState(() => isResending = true);
    final sent =
        await auth.sendOtp(widget.phone, name: _name, roleId: widget.roleId);
    if (!mounted) return;
    setState(() => isResending = false);
    if (sent) {
      _otpController.clear();
      setState(() => otp = '');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    const primary = AppColors.primaryColor;
    final text = Theme.of(context).textTheme;

    return AuthPage(
      title: 'Enter the code',
      subtitle: TextSpan(
        text: 'Sent to ',
        children: [
          TextSpan(
            text: '+91 ${widget.phone}',
            style: const TextStyle(
                color: AppColors.textColor, fontWeight: FontWeight.w600),
          ),
        ],
      ),
      children: [
        LayoutBuilder(builder: (context, box) {
          final cell = ((box.maxWidth - 40) / 6).clamp(36.0, 52.0);
          return PinCodeTextField(
            appContext: context,
            controller: _otpController,
            autoDisposeControllers: false, // disposed by this screen
            length: 6,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            animationType: AnimationType.fade,
            autoFocus: true,
            enabled: !isVerifying,
            cursorColor: primary,
            enableActiveFill: true,
            backgroundColor: Colors.transparent,
            textStyle: text.headlineSmall,
            onChanged: (value) => setState(() => otp = value),
            onCompleted: (value) {
              setState(() => otp = value);
              FocusScope.of(context).unfocus();
            },
            pinTheme: PinTheme(
              shape: PinCodeFieldShape.box,
              borderRadius: BorderRadius.circular(AppRadius.control),
              fieldHeight: 56,
              fieldWidth: cell,
              borderWidth: 1,
              activeColor: AppColors.fieldBorder,
              selectedColor: primary,
              inactiveColor: AppColors.fieldBorder,
              disabledColor: AppColors.border,
              activeFillColor: Colors.white,
              selectedFillColor: Colors.white,
              inactiveFillColor: Colors.white,
            ),
          );
        }),
        const SizedBox(height: 8),
        SubmitButton('Verify OTP',
            onPressed: otp.length == 6 ? _verifyOtp : null, busy: isVerifying),
        const SizedBox(height: 12),
        TextButton(
          onPressed: isResending || isVerifying ? null : _resendCode,
          child: Text(isResending ? 'Sending a new code…' : 'Resend Code'),
        ),
        TextButton(
          onPressed: isVerifying ? null : () => Navigator.pop(context),
          child: const Text('Change number'),
        ),
      ],
    );
  }
}
