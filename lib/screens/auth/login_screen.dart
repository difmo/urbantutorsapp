import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/auth_controller.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

import 'otp_screen.dart'; // ✅ FIX: Import your OTP screen here

class LoginScreen extends StatefulWidget {
  final String role;
  final int roleId;

  const LoginScreen({super.key, required this.role, required this.roleId});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();

  final AuthController auth = Get.find<AuthController>();

  bool _isChecked = false;
  bool _sending = false;
  String? _phoneError;
  bool _termsError = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  // Send OTP
  Future<void> _sendOtp() async {
    if (_sending) return;
    final phone = _phoneController.text.trim();

    final validPhone = RegExp(r'^[1-9]\d{9}$').hasMatch(phone);
    setState(() {
      _phoneError =
          validPhone ? null : 'Please enter a valid 10-digit mobile number';
      _termsError = !_isChecked;
    });
    if (!validPhone || !_isChecked) return;

    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    final sent = await auth.sendOtpForLogin(phone, roleId: widget.roleId);
    if (!mounted) return;
    setState(() => _sending = false);
    if (!sent) return; // the controller already showed the error

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OTPScreen(
          phone: phone,
          role: widget.role,
          roleId: widget.roleId,
          otp: '',
          name: '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      title: 'Log in',
      subtitle:
          const TextSpan(text: "We'll send a 6-digit code to your mobile."),
      children: [
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          textInputAction: TextInputAction.done,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 10,
          onChanged: (_) {
            if (_phoneError != null) setState(() => _phoneError = null);
          },
          onSubmitted: (_) => _sendOtp(),
          decoration: InputDecoration(
            labelText: 'Mobile number',
            prefixText: '+91  ',
            counterText: '',
            errorText: _phoneError,
          ),
        ),
        const SizedBox(height: 12),
        TermsCheckbox(
          value: _isChecked,
          error: _termsError,
          onChanged: (v) => setState(() {
            _isChecked = v;
            _termsError = false;
          }),
        ),
        const SizedBox(height: 20),
        SubmitButton('Send OTP', onPressed: _sendOtp, busy: _sending),
        const SizedBox(height: 12),
        Text(
          'Logging in as ${Fmt.title(widget.role)}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
