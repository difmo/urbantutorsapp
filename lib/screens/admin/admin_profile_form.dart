import 'package:urbantutorsapp/utils/notify.dart';
import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/utils/email_utils.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/utils/current_place.dart';
import 'package:image_picker/image_picker.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/admin/admin_dashboard.dart';
import 'package:urbantutorsapp/screens/admin/admin_pending_screen.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/welcome/welcome_screen.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';
import 'package:urbantutorsapp/utils/app_log.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

class AdminProfileForm extends StatefulWidget {
  const AdminProfileForm({super.key});
  @override
  State<AdminProfileForm> createState() => _TutorProfileFormScreenState();
}

class _TutorProfileFormScreenState extends State<AdminProfileForm> {
  final _formKey = GlobalKey<FormState>();

  // Text controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController localityController = TextEditingController();
  final TextEditingController remarkController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController experienceController = TextEditingController();
  final TextEditingController pinCodeController = TextEditingController();

  // External controllers
  final LocationController _locationController = Get.find<LocationController>();
  final ProfileUpdateController profileUpdateController =
      Get.put(ProfileUpdateController());
  final MasterDataController _masterDataController =
      Get.put(MasterDataController());

  String? selectedState;
  String? selectedIdType;

  final ImagePicker _picker = ImagePicker();
  XFile? _profileImage;
  XFile? _frontIdImage;
  XFile? _backIdImage;

  // Location data
  String? _latitude;
  String? _longitude;
  String? _placeId;

  bool _overlayLoading = false;

  // ===== GetX workers we must dispose=====
  late final Worker _wTutorData;
  late final Worker _wRouteOnce;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation(quiet: true);
    profileUpdateController.fetchProfileForAdmin();
    _masterDataController.fetchMasterData();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final savedEmail = await StorageService.getUserEmail();
      if (savedEmail != null &&
          savedEmail.isNotEmpty &&
          savedEmail.toLowerCase() != 'null' &&
          emailController.text.isEmpty) {
        emailController.text = savedEmail;
        if (mounted) setState(() {});
      }
    });
    _wTutorData = ever(profileUpdateController.adminProfileData, (student) {
      AppLog.i('[UI] AdminProfileData changed ');

      if (!mounted || student == null) return;
      nameController.text =
          _capitalizeEach(student.fullName ?? student.tutorburoName ?? '');
      phoneController.text = _digitsOnly(student.tutorburoMobile?.toString() ??
          student.phone?.toString() ??
          '');
      final emailVal = (student.email ?? '').toString().trim();
      if (emailVal.isNotEmpty &&
          emailVal.toLowerCase() != 'null' &&
          emailController.text.isEmpty) {
        emailController.text = emailVal;
      }
      localityController.text = _capitalizeEach(student.location ?? '');
      selectedState = student.state;
      setState(() {});
    });
    // 2) Route ONCE depending on profile_status (do not re-attach on refresh)
    _wRouteOnce = once(profileUpdateController.adminProfileData, (student) {
      if (!mounted || student == null) return;
      final status = student.tutorburoProfileStatus;
      if (status == 0) {
        // stay here (profile not submitted yet)
      } else if (status == 1) {
        Get.offAll(() => const AdminPendingScreen());
      } else if (status == 2) {
        Get.offAll(() => const AdminDashboard());
      } else {
        Get.offAll(() => const WelcomeScreen());
      }
    });
  }

  @override
  void dispose() {
    _wTutorData.dispose();
    _wRouteOnce.dispose();

    nameController.dispose();
    emailController.dispose();
    localityController.dispose();
    remarkController.dispose();
    priceController.dispose();
    phoneController.dispose();
    pinCodeController.dispose();
    super.dispose();
  }

  // === Helpers ===
  Future<void> _pickImage(ImageSource source, String type) async {
    final picked = await _picker.pickImage(
      source: source,
      // ID photos are sent as base64 text; keep them small enough for the
      // server's upload limits.
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 70,
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        if (type == "profile") _profileImage = picked;
        if (type == "front") _frontIdImage = picked;
        if (type == "back") _backIdImage = picked;
      });
    }
    if (mounted && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  void _showPickerOptions(String type) {
    _pickImage(ImageSource.camera, type);
  }

  Future<String?> _fileToBase64(XFile? file) async {
    if (file == null) return null;
    final bytes = await File(file.path).readAsBytes();
    return "data:image/${file.path.split('.').last};base64,${base64Encode(bytes)}";
  }

  void _refreshAdminProfile() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => AdminPendingScreen()),
      (route) => false,
    );
    // Only triggers fetch; DOES NOT add any listeners.
    profileUpdateController.fetchProfileForAdmin();
  }

  // Capitalize helpers
  String _capitalizeEach(String text) {
    return text.split(' ').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  String _digitsOnly(String s) {
    return s.replaceAll(RegExp(r'[^0-9]'), '');
  }

  // Get current location
  bool _locating = false;

  /// Fills the address from the phone's position. [quiet] is for doing it
  /// unasked: nothing is announced and nothing already filled in is replaced.
  Future<void> _getCurrentLocation({bool quiet = false}) async {
    if (!quiet) setState(() => _locating = true);
    final place = await findCurrentPlace(quiet: quiet);
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (place == null) return;
      if (!quiet || (_latitude ?? '').isEmpty) {
        _latitude = place.latitude;
        _longitude = place.longitude;
      }
      if (place.pincode.isNotEmpty &&
          (!quiet || pinCodeController.text.trim().isEmpty)) {
        pinCodeController.text = place.pincode;
      }
    });
  }

  Future<void> onSavePressed() async {
    if (!_formKey.currentState!.validate()) return;
    final userIdStr = await StorageService.getUserId();
    if (userIdStr == null) {
      notify('Error', 'User not logged in');
      return;
    }

    // Validate phone number: numeric and reasonable length (10+ digits)
    final phoneDigits = _digitsOnly(phoneController.text);
    if (phoneDigits.length < 10) {
      notify('Validation',
          'Please enter a valid phone number (at least 10 digits)');
      return;
    }

    final emailError = validateEmail(emailController.text);
    if (emailError != null) {
      notify('Validation', emailError);
      return;
    }

    if (mounted) setState(() => _overlayLoading = true);
    try {
      // Ensure text fields have capitalized first letters
      final profileBase64 = await _fileToBase64(_profileImage) ?? '';
      final frontBase64 = await _fileToBase64(_frontIdImage) ?? '';
      final backBase64 = await _fileToBase64(_backIdImage) ?? '';
      final bureauName = _capitalizeEach(nameController.text.trim());
      final emailVal = emailController.text.trim();

      final req = {
        "user_id": userIdStr,
        "tutor_bureau_name": bureauName,
        "name": bureauName,
        "full_name": bureauName,
        "fullName": bureauName,
        "tutor_bureau_email": emailVal,
        "tutorburo_email": emailVal,
        "email": emailVal,
        "bureau_email": emailVal,
        "profile_verify_phone": phoneDigits,
        "phone": phoneDigits,
        "mobile": phoneDigits,
        "location": _capitalizeEach(localityController.text.trim()),
        "state": selectedState ?? "Delhi",
        "idtype": (selectedIdType == 'Voter ID' ||
                selectedIdType?.toLowerCase() == 'voter id')
            ? 'VoterID'
            : (selectedIdType ?? "Aadhar"),
        "idType": (selectedIdType == 'Voter ID' ||
                selectedIdType?.toLowerCase() == 'voter id')
            ? 'VoterID'
            : (selectedIdType ?? "Aadhar"),
        "profile_picture": profileBase64,
        "profile_image": profileBase64,
        "image": profileBase64,
        "frontid": frontBase64,
        "front_id": frontBase64,
        "backid": backBase64,
        "back_id": backBase64,
        "place_id": _placeId ?? "",
        "latitude": _latitude ?? "",
        "longitude": _longitude ?? "",
        "pincode": pinCodeController.text.trim(),
      };

      if (emailVal.isNotEmpty) {
        await StorageService.saveUserEmail(emailVal);
      }

      // The controller shows the server's success/failure message.
      final saved = await profileUpdateController.updateAdminProfileVerify(req);
      if (!saved) return; // stay on the form so the user can fix and retry
      if (emailVal.isNotEmpty) {
        await StorageService.saveUserEmail(emailVal);
      }
      // Submitted: wait for verification (status 1) until the server says
      // otherwise.
      await StorageService.saveIsProfileStatus(1);
      await profileUpdateController.fetchProfileForAdmin();
      _refreshAdminProfile();
    } catch (e) {
      notify('Error', e.toString());
    } finally {
      if (mounted) setState(() => _overlayLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? file(XFile? f) => f == null ? null : FileImage(File(f.path));
    return FormPage(
      title: 'Set up your bureau',
      formKey: _formKey,
      busy: _overlayLoading,
      action: 'Submit for verification',
      onAction: onSavePressed,
      children: [
        PhotoField(
            image: file(_profileImage),
            name: nameController.text,
            icon: Icons.storefront_outlined,
            onTap: () => _showPickerOptions('profile')),
        const SizedBox(height: 16),
        FormSection('Your bureau', children: [
          AppField('Bureau name', nameController),
          AppField.phone('Phone number', phoneController),
          AppField('Email', emailController,
              hint: 'name@example.com',
              keyboard: TextInputType.emailAddress,
              validator: validateEmail),
        ]),
        FormSection('Address', children: [
          LocalityField(
            controller: localityController,
            location: _locationController,
            format: _capitalizeEach,
            decoration: (suffix) =>
                InputDecoration(labelText: 'Locality', suffixIcon: suffix),
          ),
          AppField(
            'Pincode',
            pinCodeController,
            keyboard: TextInputType.number,
            digits: 6,
            optional: true,
            validator: (v) => (v ?? '').isEmpty ? null : validatePincode(v),
          ),
          UseLocationButton(busy: _locating, onPressed: _getCurrentLocation),
          AppSelect<String>('State',
              value: selectedState,
              optional: true,
              options: sameLabels(indianStates),
              onChanged: (v) => setState(() => selectedState = v)),
        ]),
        FormSection('Identity proof',
            note: 'Our team uses this to verify you.',
            children: [
              AppSelect<String>('ID type',
                  value: selectedIdType,
                  optional: true,
                  options: sameLabels(const ['Aadhar', 'Voter ID', 'Passport']),
                  onChanged: (v) => setState(() => selectedIdType = v)),
              Row(
                children: [
                  Expanded(
                      child: IdPhotoField('Front side',
                          image: file(_frontIdImage),
                          onTap: () => _showPickerOptions('front'))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: IdPhotoField('Back side',
                          image: file(_backIdImage),
                          onTap: () => _showPickerOptions('back'))),
                ],
              ),
            ]),
      ],
    );
  }
}
