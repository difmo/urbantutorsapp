import 'package:flutter/material.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';

/// What the user chose in [showNewUserSheet].
class NewUserChoice {
  const NewUserChoice.create(String this.name);
  const NewUserChoice.changeNumber() : name = null;

  /// The name to register with, or null to go back and change the number.
  final String? name;
}

/// Shown after the OTP of a number that has no account yet: asks only for the
/// missing name. Returns null if the sheet is dismissed.
Future<NewUserChoice?> showNewUserSheet(
  BuildContext context, {
  required String phone,
  required String role,
}) =>
    showModalBottomSheet<NewUserChoice>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _NewUserSheet(phone: phone, role: role),
    );

class _NewUserSheet extends StatefulWidget {
  const _NewUserSheet({required this.phone, required this.role});

  final String phone;
  final String role;

  @override
  State<_NewUserSheet> createState() => _NewUserSheetState();
}

class _NewUserSheetState extends State<_NewUserSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, NewUserChoice.create(_nameController.text.trim()));
  }

  String? _validateName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) return 'Please enter your name';
    // "User" is the app's placeholder and is never sent to the server.
    final lower = name.toLowerCase();
    if (name.length < 2 || lower == 'user' || lower == 'urban user') {
      return 'Please enter your real name';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.role.trim().toLowerCase();
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Welcome to Urban Tutors!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                "+91 ${widget.phone} doesn't have an account yet. "
                'Enter your name to create your $role account.',
                style: const TextStyle(
                    fontSize: 15, height: 1.45, color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameController,
                autofocus: true,
                maxLength: 50,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.name],
                onFieldSubmitted: (_) => _submit(),
                validator: _validateName,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submit,
                child: const Text('Create account'),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, const NewUserChoice.changeNumber()),
                child: const Text('Use a different number'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
