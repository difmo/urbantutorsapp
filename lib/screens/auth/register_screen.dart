import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:urbantutorsapp/controllers/auth_controller.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  final String role;
  final int roleId;

  const RegisterScreen({super.key, required this.role, required this.roleId});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final AuthController auth = Get.find<AuthController>();
  bool _agreed = false;
  bool _sending = false;
  bool _termsError = false;
  Future<void> _sendOtp() async {
    if (_sending) return;
    final valid = _formKey.currentState!.validate();
    setState(() => _termsError = !_agreed);
    if (!valid || !_agreed) return;

    final name = Fmt.title(_nameController.text);
    final phone = _phoneController.text.trim();
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('reg_name', name);
    await prefs.setString('reg_phone', phone);
    final sent = await auth.sendOtp(phone, name: name, roleId: widget.roleId);
    if (!mounted) return;
    setState(() => _sending = false);
    if (!sent) return; // the controller already showed the error

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OTPScreen(
          role: widget.role,
          phone: phone,
          roleId: widget.roleId,
          name: name,
          otp: '',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      title: 'Create an account',
      subtitle:
          TextSpan(text: 'Join Urban Tutors as ${Fmt.title(widget.role)}.'),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Please enter your full name'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 10,
                onFieldSubmitted: (_) => _sendOtp(),
                decoration: const InputDecoration(
                  labelText: 'Mobile number',
                  prefixText: '+91  ',
                  counterText: '',
                ),
                validator: (v) =>
                    RegExp(r'^[1-9]\d{9}$').hasMatch((v ?? '').trim())
                        ? null
                        : 'Please enter a valid 10-digit mobile number',
              ),
              const SizedBox(height: 12),
              TermsCheckbox(
                value: _agreed,
                error: _termsError,
                onChanged: (v) => setState(() {
                  _agreed = v;
                  _termsError = false;
                }),
              ),
              const SizedBox(height: 20),
              SubmitButton('Continue', onPressed: _sendOtp, busy: _sending),
            ],
          ),
        ),
      ],
    );
  }
}
