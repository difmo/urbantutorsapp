part of 'admin_profile_screen.dart';

abstract class _AdminProfileScreenActions extends _AdminProfileScreenBase {
  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        Get.snackbar('Error', 'Location services are disabled');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          Get.snackbar('Error', 'Location permission denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        Get.snackbar('Error', 'Location permissions are permanently denied');
        return;
      }

      if (mounted) setState(() => _locLoading = true);

      Position position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );

      // Get address from coordinates with resilient HTTP fallback
      final geo = await GeoHelper.getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );
      final postalCode = geo?.postalCode;

      if (mounted) {
        setState(() {
          _latitude = position.latitude.toString();
          _longitude = position.longitude.toString();
          if (postalCode != null && postalCode.isNotEmpty) {
            _zipcodeCtrl.text = postalCode;
          }
          _locLoading = false;
        });
        Get.snackbar('Success', 'Location retrieved successfully',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green.shade100);
      }
    } catch (e) {
      if (mounted) setState(() => _locLoading = false);
      Get.snackbar('Error', 'Failed to get location: $e');
    }
  }

  Future<void> _pickImage(ImageSource source, {required bool isAgency}) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 65,
    );
    if (picked != null) {
      String persistentPath = picked.path;
      try {
        final dir = await getApplicationDocumentsDirectory();
        final ext = picked.path.split('.').last;
        final filename = isAgency
            ? 'persistent_agency_logo.$ext'
            : 'persistent_profile_image.$ext';
        final target = File('${dir.path}/$filename');
        final copied = await File(picked.path).copy(target.path);
        persistentPath = copied.path;
      } catch (e) {
        debugPrint('Could not copy image to persistent app storage: $e');
      }

      if (isAgency) {
        _agencyLogo = XFile(persistentPath);
        _agencyLogoUrl = persistentPath;
        await StorageService.saveAgencyLogo(persistentPath);
      } else {
        _profileImage = XFile(persistentPath);
        _profileImageUrl = persistentPath;
      }
      if (mounted) setState(() {});
    }
    if (mounted && Navigator.canPop(context)) Navigator.pop(context);
  }

  void _showPickerOptions({required bool isAgency}) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text("Camera"),
              onTap: () => _pickImage(ImageSource.camera, isAgency: isAgency),
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text("Gallery"),
              onTap: () => _pickImage(ImageSource.gallery, isAgency: isAgency),
            ),
            if ((isAgency
                ? (_agencyLogo != null || _agencyLogoUrl != null)
                : (_profileImage != null || _profileImageUrl != null)))
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text("Remove"),
                onTap: () async {
                  if (isAgency) {
                    _agencyLogo = null;
                    _agencyLogoUrl = null;
                    await StorageService.saveAgencyLogo('');
                  } else {
                    _profileImage = null;
                    _profileImageUrl = null;
                  }
                  if (mounted) setState(() {});
                  if (mounted && Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  // Shortcuts for onEdit
  void _showProfilePickerOptions() => _showPickerOptions(isAgency: false);

  void _showAgencyPickerOptions() => _showPickerOptions(isAgency: true);

  Future<Map<String, dynamic>> _buildUpdatePayload(int userId) async {
    final profileBase64 = await _fileToBase64(_profileImage);
    final agencyBase64 = await _fileToBase64(_agencyLogo);

    int? profileId;
    final stored = _p.adminProfileData.value;
    if (stored != null) {
      try {
        profileId = stored.tutorburoProfileId;
      } catch (_) {
        profileId = null;
      }
    }

    final emailVal = _emailCtrl.text.trim();
    final agencyNameVal = _agencyNameCtrl.text.trim();
    final businessYearVal = _bussinessInYearCtrl.text.trim();
    final fullNameVal = _fullNameCtrl.text.trim();
    final phoneVal = _phoneCtrl.text.trim();

    final Map<String, dynamic> payload = {
      "user_id": userId,
      if (profileId != null) "tutorburo_profile_id": profileId,
      "full_name": fullNameVal,
      "phone": phoneVal,
      "email": emailVal,
      "tutor_bureau_email": emailVal,
      "agency_name": agencyNameVal,
      "year_in_bussiness": businessYearVal,
      "year_in_business": businessYearVal,
      "fb_link": _fbPageLinkCtrl.text.trim(),
      "insta_link": _instaLinkCtrl.text.trim(),
      "tel_link": _teleLinkCtrl.text.trim(),
      "location": _localityCtrl.text.trim(),
      "place_id": _placeId ?? "",
      "latitude": _latitude ?? "",
      "longitude": _longitude ?? "",
      "pincode": _zipcodeCtrl.text.trim(),
      "state": stateVal ?? '',
      "account_holder_name": _accountHolderNameCtrl.text.trim(),
      "bank_name": _bankNameCtrl.text.trim(),
      "account_number": _accountNumberCtrl.text.trim(),
      "ifsc_code": _ifscCodeCtrl.text.trim(),
    };

    if (profileBase64 != null && profileBase64.isNotEmpty) {
      payload['profile_picture'] = profileBase64;
    } else {
      final existingPic = stored?.profilePicture;
      if (existingPic != null && existingPic.isNotEmpty) {
        if (!existingPic.startsWith('http') && File(existingPic).existsSync()) {
          final localB64 = await _fileToBase64(XFile(existingPic));
          if (localB64 != null && localB64.isNotEmpty) {
            payload['profile_picture'] = localB64;
          }
        } else if (!existingPic.contains('urbantutors.pro/data/') &&
            !existingPic.startsWith('/data/') &&
            !existingPic.startsWith('/storage/')) {
          payload['profile_picture'] = existingPic;
        }
      }
    }

    if (agencyBase64 != null && agencyBase64.isNotEmpty) {
      payload['agency_logo'] = agencyBase64;
    } else {
      final existingLogo =
          stored?.agencyLogo ?? await StorageService.getAgencyLogo();
      if (existingLogo != null && existingLogo.isNotEmpty) {
        if (!existingLogo.startsWith('http') &&
            File(existingLogo).existsSync()) {
          final localB64 = await _fileToBase64(XFile(existingLogo));
          if (localB64 != null && localB64.isNotEmpty) {
            payload['agency_logo'] = localB64;
          }
        } else if (!existingLogo.contains('urbantutors.pro/data/') &&
            !existingLogo.startsWith('/data/') &&
            !existingLogo.startsWith('/storage/')) {
          payload['agency_logo'] = existingLogo;
        }
      }
    }

    return payload;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    // The server rejects profiles without coordinates.
    if ((_latitude ?? '').isEmpty || (_longitude ?? '').isEmpty) {
      Get.snackbar('Location Needed',
          'Tap the location button to set your current location, then save.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => _saving = true);
    try {
      final uidStr = await StorageService.getUserId();
      final userId = int.tryParse('$uidStr') ?? 0;
      if (userId <= 0) {
        Get.snackbar('Error', 'No User ID Found',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.redAccent,
            colorText: Colors.white);
        return;
      }

      final emailVal = _emailCtrl.text.trim();
      if (emailVal.isNotEmpty) {
        await StorageService.saveUserEmail(emailVal);
      }
      if (_agencyLogo != null) {
        await StorageService.saveAgencyLogo(_agencyLogo!.path);
      }

      final bruaeProfileRequest = await _buildUpdatePayload(userId);

      final ok = await _p.updateAdminProfile(bruaeProfileRequest);
      if (ok == true) {
        if (emailVal.isNotEmpty) {
          await StorageService.saveUserEmail(emailVal);
        }
        await _p.fetchProfileForAdmin();
        await _hydrate();
        setState(() {
          if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
            _profileImage = null;
          }
          if (_agencyLogoUrl != null && _agencyLogoUrl!.isNotEmpty) {
            _agencyLogo = null;
          }
        });
      }
    } catch (e) {
      debugPrint('Failed $e');
      Get.snackbar('Error', 'Failed to update profile',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.redAccent,
          colorText: Colors.white);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
