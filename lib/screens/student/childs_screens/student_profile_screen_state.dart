part of 'student_profile_screen.dart';

abstract class _StudentProfileScreenBase extends State<StudentProfileScreen> {
  // Controllers (late because we init in initState)
  late final ProfileUpdateController _p;

  final MasterDataController _master = Get.isRegistered<MasterDataController>()
      ? Get.find<MasterDataController>()
      : Get.put(MasterDataController());

  final LeadMetaController _leadMeta = Get.isRegistered<LeadMetaController>()
      ? Get.find<LeadMetaController>()
      : Get.put(LeadMetaController());

  final LocationController _loc = Get.isRegistered<LocationController>()
      ? Get.find<LocationController>()
      : Get.put(LocationController());

  // Form state
  final _formKey = GlobalKey<FormState>();

  bool _saving = false;

  // Text controllers
  final _nameCtrl = TextEditingController();

  final _mobileCtrl = TextEditingController();

  final _localityCtrl = TextEditingController();

  final pinCodeController = TextEditingController();

  // Location data
  String? _latitude;

  String? _longitude;

  String? _placeId;

  // selects
  int? _boardId;

  int? _classId;

  String? selectedBoardName = "Board";

  String? selectedClassName = 'Class';

  late final CoinsController _c;

  // Image picker
  final ImagePicker _picker = ImagePicker();

  XFile? _profileImage;

  String? _profileImageUrl;

  String? _resolveImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    // TODO: replace with your API base:
    const base = 'https://urbantutors.pro/';
    return '$base$path';
  }

  final List<Worker> _workers = [];

  @override
  void initState() {
    super.initState();
    // CoinsController
    _c = Get.isRegistered<CoinsController>()
        ? Get.find<CoinsController>()
        : Get.put(CoinsController());
    WidgetsBinding.instance.addPostFrameCallback((_) => _c.refreshAll());

    // ProfileUpdateController (do NOT fetch twice)
    _p = Get.isRegistered<ProfileUpdateController>()
        ? Get.find<ProfileUpdateController>()
        : Get.put(ProfileUpdateController());

    // Fetch master data and profile then hydrate (single fetch)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (_master.masterData.value == null) {
          await _master.fetchMasterData();
        }
        if (!_p.isLoading.value) {
          // single fetch after frame
          await _p.fetchProfileForStudent();
        }
        await _hydrate();
        // Only to fill in a missing address; never replace a saved one.
        if (mounted && _localityCtrl.text.trim().isEmpty) {
          _getCurrentLocation();
        }
      } catch (e, st) {
        debugPrint('init hydrate error: $e\n$st');
      }
    });

    // Re-hydrate whenever the profile RX changes
    _workers.add(ever(_p.studentprofileData, (_) async {
      try {
        await _hydrate();
      } catch (e) {
        debugPrint('ever hydrate error: $e');
      }
    }));
  }

  Future<void> _hydrate() async {
    final p = _p.studentprofileData.value;
    if (p == null) {
      // clear fields if no profile
      if (mounted) {
        _nameCtrl.text = '';
        _mobileCtrl.text = '';
        _localityCtrl.text = '';
        pinCodeController.text = '';
        _profileImageUrl = null;
        _latitude = null;
        _longitude = null;
        _placeId = null;
        setState(() {
          _boardId = null;
          _classId = null;
        });
      }
      return;
    }

    // populate fields safely without wiping user's text with empty or default values
    final incomingName = (p.studentName ?? '').trim();
    if (incomingName.isNotEmpty && incomingName.toLowerCase() != 'user') {
      _nameCtrl.text = incomingName;
    } else if (_nameCtrl.text.trim().isEmpty) {
      final cached = StorageService.cachedUserName;
      if (cached != null &&
          cached.trim().isNotEmpty &&
          cached.trim().toLowerCase() != 'user') {
        _nameCtrl.text = cached.trim();
      }
    }

    final incomingMobile = (p.mobile ?? '').trim();
    if (incomingMobile.isNotEmpty && incomingMobile != '0000000000') {
      _mobileCtrl.text = incomingMobile;
    } else if (_mobileCtrl.text.trim().isEmpty) {
      // A new account has no number on the server's profile yet.
      final phone = await StorageService.getUserPhoneNumber();
      if (!mounted) return;
      _mobileCtrl.text = (phone ?? '').trim();
    }

    if ((p.location ?? '').trim().isNotEmpty) {
      _localityCtrl.text = p.location!.trim();
    }

    // Load pincode
    if (p.pincode != null && p.pincode! > 0) {
      pinCodeController.text = p.pincode.toString();
    }

    // Load location data
    if ((p.latitude ?? '').isNotEmpty) _latitude = p.latitude;
    if ((p.longitude ?? '').isNotEmpty) _longitude = p.longitude;
    if ((p.placeId ?? '').isNotEmpty) _placeId = p.placeId;

    // Image from server
    if ((p.profilePicture ?? '').isNotEmpty) {
      _profileImageUrl = _resolveImageUrl(p.profilePicture);
    }

    // Resolve Board
    int? boardId = (p.boardId != null && p.boardId! > 0) ? p.boardId : _boardId;
    final boardName = (p.boardName ?? '').trim().toLowerCase();
    final boards = _master.masterData.value?.data.boardLead ?? const [];
    if (boardId == null && boardName.isNotEmpty) {
      for (final b in boards) {
        if (b.boardLabel.toString().trim().toLowerCase() == boardName) {
          boardId = b.boardId;
          break;
        }
      }
    }
    if (boardId != null) {
      for (final b in boards) {
        if (b.boardId == boardId) {
          selectedBoardName = b.boardLabel;
          break;
        }
      }
    } else if (p.boardName != null && p.boardName!.isNotEmpty) {
      selectedBoardName = p.boardName;
    }

    // Load classes for the board first, then set IDs
    int? classId =
        (p.courseId != null && p.courseId! > 0) ? p.courseId : _classId;
    if (boardId != null) {
      await _leadMeta.loadClasses(boardId);
      final className = (p.courseName ?? '').trim().toLowerCase();
      if (classId == null && className.isNotEmpty) {
        for (final c in _leadMeta.classes) {
          if (c.className.trim().toLowerCase() == className) {
            classId = c.classId;
            break;
          }
        }
      }
      if (classId != null) {
        for (final c in _leadMeta.classes) {
          if (c.classId == classId) {
            selectedClassName = c.className;
            break;
          }
        }
      } else if (p.courseName != null && p.courseName!.isNotEmpty) {
        selectedClassName = p.courseName;
      }
    }

    if (!mounted) return;
    setState(() {
      _boardId = boardId;
      _classId = classId;
    });
  }

  @override
  void dispose() {
    for (final w in _workers) {
      w.dispose();
    }
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _localityCtrl.dispose();
    super.dispose();
  }

  // Get current location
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

      // Show loading indicator
      if (mounted) setState(() {});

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
      final locality = geo?.locality;

      if (mounted) {
        setState(() {
          _latitude = position.latitude.toString();
          _longitude = position.longitude.toString();
          // Use locality as place_id if available, otherwise use coordinates
          _placeId = locality?.isNotEmpty == true
              ? locality
              : '${position.latitude},${position.longitude}';

          if (postalCode != null && postalCode.isNotEmpty) {
            pinCodeController.text = postalCode;
          }

          // Update locality field if we got address info
          if (locality != null && locality.isNotEmpty) {
            _localityCtrl.text = locality;
          }
        });
        Get.snackbar('Success', 'Location retrieved successfully',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green.shade100);
      }
    } catch (e) {
      if (mounted) setState(() {});
      Get.snackbar('Error', 'Failed to get location: $e');
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 80);
      if (picked != null) {
        if (!mounted) return;
        setState(() => _profileImage = picked);
      }
    } catch (e) {
      debugPrint('Image pick error: $e');
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  void _showPickerOptions() {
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
              onTap: () => _pickImage(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text("Gallery"),
              onTap: () => _pickImage(ImageSource.gallery),
            ),
            if (_profileImage != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text("Remove"),
                onTap: () {
                  if (mounted) {
                    setState(() => _profileImage = null);
                    Navigator.pop(context);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<String?> _fileToBase64(XFile? file) async {
    if (file == null) return null;
    try {
      final bytes = await File(file.path).readAsBytes();
      final ext = file.path.split('.').last.toLowerCase();
      return "data:image/$ext;base64,${base64Encode(bytes)}";
    } catch (e) {
      debugPrint('fileToBase64 error: $e');
      return null;
    }
  }

  num _toNum(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v;
    return num.tryParse(v.toString()) ?? 0;
  }

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  ImageProvider? _avatarProvider() {
    if (_profileImage != null) return FileImage(File(_profileImage!.path));
    if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
      return NetworkImage(_profileImageUrl!);
    }
    return null;
  }

  bool _isGeneric(String? s) {
    if (s == null) return true;
    final t = s.trim().toLowerCase();
    return t.isEmpty ||
        t == 'user' ||
        t == 'student' ||
        t == 'urban user' ||
        t == 'tutor';
  }

  String _resolveName(String? serverName) {
    final s = (serverName ?? '').trim();
    final cached = StorageService.cachedUserName?.trim() ?? '';
    if (!_isGeneric(s)) return s;
    if (!_isGeneric(cached)) return cached;
    return 'Student';
  }

  String _initialFromName(String? name) {
    final n = _resolveName(name);
    return n.characters.first.toUpperCase();
  }

  Future<void> _save() async {
    if (!checkForm(_formKey)) return;

    if (_boardId == null || _classId == null) {
      if (mounted) {
        Get.snackbar('Missing info', 'Please select Board and Class',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.redAccent,
            colorText: Colors.white);
      }
      return;
    }

    if (!mounted) return;
    setState(() => _saving = true);

    try {
      final uidStr = await StorageService.getUserId();
      final userId =
          (int.tryParse('$uidStr') != null && int.tryParse('$uidStr')! > 0)
              ? int.tryParse('$uidStr')!
              : (_p.studentprofileData.value?.id ?? 0);
      if (userId <= 0) {
        throw const ApiException(
            'We could not find your account. Please log in again.');
      }

      // Get pincode from controller
      final pincodeText = pinCodeController.text.trim();
      final pincode = int.tryParse(pincodeText) ?? 0;

      // Use GPS location data if available, otherwise try LocationController
      String placeId = _placeId ?? '';
      String latitude = _latitude ?? '';
      String longitude = _longitude ?? '';

      final profileBase64 = await _fileToBase64(_profileImage);

      final newName = _nameCtrl.text.trim();
      final newMobile = _mobileCtrl.text.trim();
      final boards = _master.masterData.value?.data.boardLead ?? const [];
      String currentBoardName = selectedBoardName ?? '';
      for (final b in boards) {
        if (b.boardId == _boardId) {
          currentBoardName = b.boardLabel;
          break;
        }
      }
      String currentClassName = selectedClassName ?? '';
      for (final c in _leadMeta.classes) {
        if (c.classId == _classId) {
          currentClassName = c.className;
          break;
        }
      }

      final stored = _p.studentprofileData.value;

      // A subject id belongs to one class, so after a class change the stored
      // id has to be swapped for the same subject in the new class.
      int? subjectId = stored?.subjectId;
      if (subjectId != null && subjectId > 0) {
        try {
          subjectId = await _leadMeta.subjectForClass(
            boardId: _boardId!,
            classId: _classId!,
            currentId: subjectId,
            name: stored?.subjectName ?? '',
          );
        } catch (e) {
          if (_classId != stored?.courseId) rethrow;
          // Class unchanged: the stored subject is still the right one.
        }
      }

      final req = {
        'user_id': userId,
        'student_name': newName,
        'name': newName,
        'full_name': newName,
        'mobile': newMobile,
        'phone': newMobile,
        'board_id': _boardId,
        'board_name': currentBoardName,
        'course_id': _classId,
        'class_id': _classId,
        'course_name': currentClassName,
        'class_name': currentClassName,
        // Server requires 'price' to be at least 300.
        // Preserve user's existing budget if valid, otherwise fallback to 300.
        'price': (() {
          final rawPrice = (stored?.price ?? '').toString().trim();
          final parsedPrice = double.tryParse(rawPrice) ?? 0.0;
          return parsedPrice >= 300 ? parsedPrice.round() : 300;
        })(),
        'location': _localityCtrl.text.trim(),
        'pincode': pincode,
        // No field for it here: resend the stored one so it isn't erased.
        'remark': stored?.remark ?? '',
        if (subjectId != null && subjectId > 0) 'subject_id': subjectId,
        if ((stored?.state ?? '').isNotEmpty) 'state': stored!.state,
        // New photo → base64; otherwise resend the stored path so the
        // existing photo is kept (an empty value could clear it).
        if (profileBase64 != null)
          'profile_picture': profileBase64
        else if ((stored?.profilePicture ?? '').isNotEmpty)
          'profile_picture': stored!.profilePicture,
        'place_id': placeId,
        'latitude': latitude,
        'longitude': longitude,
        'profile_status': 2,
        'status': 1,
        'is_verify': 1,
        'is_verified': 1,
        'verify': 1,
      };

      // The controller shows the server's success/failure message.
      final ok = await _p.updateStudentProfile(req);
      if (ok == true) {
        if (newName.isNotEmpty) {
          await StorageService.saveUserName(newName);
        }
        if (newMobile.isNotEmpty) {
          await StorageService.saveUserPhone(newMobile);
        }

        await _p.fetchProfileForStudent();
        // Parents don't wait for approval: straight back to the dashboard.
        Get.offAll(() => homeScreenFor(Roles.student, 2));
      }
    } catch (e, st) {
      debugPrint('Failed saving profile: $e\n$st');
      if (mounted) {
        Get.snackbar('Error', 'Failed to save: ${e.toString()}',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.redAccent,
            colorText: Colors.white);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
